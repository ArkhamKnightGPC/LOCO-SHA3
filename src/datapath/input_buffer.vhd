library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

-- accumulate 8-bit data-stream words, when message block of size r is formed or last block is over, send it
entity input_buffer is
    generic(
        word_size: natural := 8
    );
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic; -- clear FFs in buffer to reset LOCO-SHA3 after completing each run
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        din: in std_logic_vector(word_size-1 downto 0);
        din_valid: in std_logic; -- 0 not transferring, 1 transferring
        last_block: in std_logic; -- signal last valid word in input stream
        valid_message_block: out std_logic; -- 0 wait, 1 push to decoupling_buffer for ABSORB stage
        message_block_length: out integer range 0 to SHAKE128_bitrate; -- useful for the PADDING module
        message_block: out std_logic_vector(SHAKE128_bitrate-1 downto 0) -- we use biggest bitrate to fit all SHA-3 functions
    );
end entity input_buffer;

architecture rtl of input_buffer is

signal accumulated_input_length: integer range 0 to SHAKE128_bitrate := 0;
signal clear_SIPO, valid_message_block_internal: std_logic;

begin

FFs: entity work.SIPO
    generic map(
        word_size => word_size
    )
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        sha3_mode => sha3_mode,
        clear_all => clear,
        clear_between_blocks => clear_SIPO,
        serial_in => din,
        serial_in_valid => din_valid,
        parallel_out => message_block
    );

p0: process(clk, rst_n)
begin
    if rst_n = '0' or clear = '1' then
        accumulated_input_length <= 0;
        valid_message_block_internal <= '0';
        message_block_length <= 0;
    elsif rising_edge(clk) then
        if clock_en='1' then
            if din_valid = '0' then
                valid_message_block_internal <= '0';
            else
                if sha3_mode="000" and accumulated_input_length + word_size >= SHA3_224_bitrate then -- SIPO just got a complete message block for SHA3-224
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                elsif sha3_mode="001" and accumulated_input_length + word_size >= SHA3_256_bitrate then -- SIPO just got a complete message block for SHA3-256
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                elsif sha3_mode="010" and accumulated_input_length + word_size >= SHA3_384_bitrate then -- SIPO just got a complete message block for SHA3-384
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                elsif sha3_mode="011" and accumulated_input_length + word_size >= SHA3_512_bitrate then -- SIPO just got a complete message block for SHA3-512
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                elsif sha3_mode="100" and accumulated_input_length + word_size >= SHAKE128_bitrate then -- SIPO just got a complete message block for SHAKE128
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                elsif sha3_mode="101" and accumulated_input_length + word_size >= SHAKE256_bitrate then -- SIPO just got a complete message block for SHAKE256
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                elsif last_block='1' then -- message block not complete, but input is finished => pad and absorb anyway
                    valid_message_block_internal <= '1';
                    message_block_length <= accumulated_input_length + word_size;
                    accumulated_input_length <= 0;
                else -- otherwise just keep incrementing!
                    valid_message_block_internal <= '0';
                    accumulated_input_length <= accumulated_input_length + word_size;
                end if;
            end if;
        end if;
    end if;
end process;

g0: entity work.rising_edge_detector
    port map(
        clk => clk,
        rst_n => rst_n,
        clock_en => clock_en,
        sig => valid_message_block_internal,
        edge => clear_SIPO -- used to clear between blocks
    );

valid_message_block <= valid_message_block_internal;

end architecture rtl;