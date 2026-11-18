library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity SIPO is
    generic(
        word_size: natural := 8
    );
    port(
        clk : in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0); -- 000 SHA3-224, 001 SHA3-256, 010 SHA3-384, 011 SHA3-512, 100 SHAKE128, 101 SHAKE256
        clear_all: in std_logic;
        clear_between_blocks: in std_logic;
        serial_in: in std_logic_vector(word_size-1 downto 0);
        serial_in_valid: in std_logic; -- 0 do not shift FF chain, 1 shift FF chain
        parallel_out: out std_logic_vector(SHAKE128_bitrate-1 downto 0)
    );
end entity SIPO;

architecture rtl of SIPO is

constant num_FFs: natural := SHAKE128_bitrate/word_size; -- use enough registers to accomodate all SHA-3 functions

constant SHA3_224_words_in_bitrate: natural := SHA3_224_bitrate/word_size;
constant SHA3_256_words_in_bitrate: natural := SHA3_256_bitrate/word_size;
constant SHA3_384_words_in_bitrate: natural := SHA3_384_bitrate/word_size;
constant SHA3_512_words_in_bitrate: natural := SHA3_512_bitrate/word_size;
constant SHAKE128_words_in_bitrate: natural := SHAKE128_bitrate/word_size;
constant SHAKE256_words_in_bitrate: natural := SHAKE256_bitrate/word_size;
signal FF_select: integer := 0;

begin

g0: entity work.indexed_FF_chain
generic map(
    word_size => word_size
)
port map(
    clk => clk,
    rst_n => rst_n,
    clock_en => clock_en,
    FF_select => FF_select,
    clear_all => clear_all,
    clear_between_blocks => clear_between_blocks,
    din => serial_in,
    parallel_out => parallel_out
);

p0: process(clk, rst_n)
begin
    if rst_n='0' or clear_all='1' then
        FF_select <= 0;
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if serial_in_valid='1' then
                if sha3_mode = "000" then
                                if (FF_select < SHA3_224_words_in_bitrate - 1) then
                                    FF_select <= FF_select + 1;
                                else
                                    FF_select <= 0;
                                end if;
                            elsif sha3_mode = "001" then
                                if (FF_select < SHA3_256_words_in_bitrate - 1) then
                                FF_select <= FF_select + 1;
                                else
                                    FF_select <= 0;
                                end if;
                            elsif sha3_mode = "010" then
                                if (FF_select < SHA3_384_words_in_bitrate - 1) then
                                FF_select <= FF_select + 1;
                                else
                                    FF_select <= 0;
                                end if;
                            elsif sha3_mode = "011" then
                                if (FF_select < SHA3_512_words_in_bitrate - 1) then
                                FF_select <= FF_select + 1;
                                else
                                    FF_select <= 0;
                                end if;
                elsif sha3_mode = "100" then
                                if (FF_select < SHAKE128_words_in_bitrate - 1) then
                                FF_select <= FF_select + 1;
                                else
                                    FF_select <= 0;
                                end if;
                elsif sha3_mode = "101" then
                if (FF_select < SHAKE256_words_in_bitrate - 1) then
                                    FF_select <= FF_select + 1;
                                else
                                    FF_select <= 0;
                                end if;
                end if;
            end if;
        end if;
    end if;
end process;

end architecture rtl;