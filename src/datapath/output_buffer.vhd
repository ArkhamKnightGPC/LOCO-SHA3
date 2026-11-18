library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

-- squeeze phase: take parallel keccak_out (size 1600) and serialize on 8-bits
entity output_buffer is
    generic(
        word_size: natural := 8
    );
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic; -- clear FFs in buffer
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        output_length: in integer;
        parallel_in: in std_logic_vector(SHAKE128_bitrate-1 downto 0); -- truncated output from KeccakF1600
        parallel_in_valid: in std_logic; -- signals new parallel_in => trigger serialization
        flush_in_progress: out std_logic;
        serial_out_valid: out std_logic;
        serial_out: out std_logic_vector(word_size-1 downto 0);
        done: out std_logic
    );
end entity output_buffer;

architecture rtl of output_buffer is

signal done_PISO, internal_flush_in_progress, serial_out_valid_internal, output_too_short: std_logic;
signal accumulated_output_length: integer := 0;

begin

FFS: entity work.PISO
    generic map(
        word_size => word_size
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        sha3_mode => sha3_mode,
        new_load => parallel_in_valid,
        shift => internal_flush_in_progress,
        parallel_in => parallel_in, -- only outer part considered for output, that's why we truncate
        done => done_PISO,
        serial_out => serial_out
    );

p0: process(clk, rst_n)
begin
    if rst_n = '0' then
        accumulated_output_length <= 0;
        internal_flush_in_progress <= '0';
        done <= '0';
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear = '1' then
                accumulated_output_length <= 0;
                internal_flush_in_progress <= '0';
                done <= '0';
            elsif parallel_in_valid = '1' then
                internal_flush_in_progress <= '1';
                done <= '0';
            elsif serial_out_valid_internal='1' then
                if accumulated_output_length + word_size >= output_length then
                    internal_flush_in_progress <= '0';
                    done <= '1';
                end if;
                accumulated_output_length <= accumulated_output_length + word_size;
            else
                internal_flush_in_progress <= '0';
            end if;
        end if;
    end if;
end process;

output_too_short <= '1' when (accumulated_output_length < output_length) else '0'; -- sometimes we need to stop before PISO is done!!
-- flush_in_progress='1' => we're processing a valid parallel_in
-- output_too_short='1' => we're still not at desired output_length
-- done_PISO='0' => we're processing only outer part of state
serial_out_valid_internal <= internal_flush_in_progress and output_too_short and (not done_PISO);
serial_out_valid <= serial_out_valid_internal;
flush_in_progress <= internal_flush_in_progress;

end architecture rtl;
