library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity input_processing_stage is
    generic(
        word_size: natural := 8
    );
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0);
        din: in std_logic_vector(word_size-1 downto 0);
        din_valid: in std_logic;
        last_block: in std_logic;
        last_block_flag: out std_logic;
        valid_message_block: out std_logic;
        padded_message_block: out std_logic_vector(SHAKE128_bitrate-1 downto 0)
    );
end entity input_processing_stage;

architecture rtl of input_processing_stage is

signal valid_message_block_internal, last_block_flag_q, last_block_flag_d: std_logic;
signal message_block_length: integer range 0 to SHAKE128_bitrate;
signal unpadded_message_block: std_logic_vector(SHAKE128_bitrate-1 downto 0);

begin

g0: entity work.input_buffer
    generic map(
        word_size => word_size
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        clear => clear,
        sha3_mode => sha3_mode,
        din => din,
        din_valid => din_valid,
        last_block => last_block,
        valid_message_block => valid_message_block_internal,
        message_block_length => message_block_length,
        message_block => unpadded_message_block
    );

last_block_flag_reg: process(clk, rst_n)
begin
    if rst_n = '0' then
        last_block_flag_q <= '0';
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear = '1' then
                last_block_flag_q <= '0';
            else
                last_block_flag_q <= last_block_flag_d;
            end if;
        end if;
    end if;
end process;

last_block_flag_d <= last_block or last_block_flag_q;
last_block_flag <= last_block_flag_q;

g1: entity work.PADDING
    port map(
        sha3_mode => sha3_mode,
        valid_message_block => valid_message_block_internal,
        message_block_length => message_block_length,
        unpadded_message_block => unpadded_message_block,
        padded_message_block => padded_message_block
    );

valid_message_block <= valid_message_block_internal;

end architecture rtl;