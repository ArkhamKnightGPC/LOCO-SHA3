library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity PISO is
    generic(
        word_size: natural := 8
    );
    port(
        clk : in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic;
        sha3_mode: in std_logic_vector(2 downto 0); -- determines where to truncate, that is how many times we want shift to occur!
        new_load: in std_logic;
        shift: in std_logic;
        parallel_in: in std_logic_vector(SHAKE128_bitrate-1 downto 0);
        done: out std_logic;
        serial_out: out std_logic_vector(word_size-1 downto 0)
    );
end entity PISO;

architecture rtl of PISO is

constant num_FFs: natural := SHAKE128_bitrate/word_size; -- use enough registers to accomodate both SHAKE128 and SHAKE256

constant SHA3_224_words_in_bitrate: natural := SHA3_224_bitrate/word_size;
constant SHA3_256_words_in_bitrate: natural := SHA3_256_bitrate/word_size;
constant SHA3_384_words_in_bitrate: natural := SHA3_384_bitrate/word_size;
constant SHA3_512_words_in_bitrate: natural := SHA3_512_bitrate/word_size;
constant SHAKE128_words_in_bitrate: natural := SHAKE128_bitrate/word_size;
constant SHAKE256_words_in_bitrate: natural := SHAKE256_bitrate/word_size;

type reg_array is array (integer range <>) of std_logic_vector(word_size-1 downto 0);
signal din, dout: reg_array(num_FFs-1 downto 0);

signal num_shifts, shift_counter: integer;
signal done_internal: std_logic;

begin

update_shift_counter: process(rst_n, clk)
begin
    if rst_n='0' then
        shift_counter <= 0;
    elsif rising_edge(clk) then
        if clock_en = '1' then
            if clear='1' or new_load='1' then
                shift_counter <= 0;
            elsif shift='1' and done_internal='0' then
                shift_counter <= shift_counter + 1;
            end if;
        end if;
    end if;
end process;

din(0) <= parallel_in(SHAKE128_bitrate-1 downto SHAKE128_bitrate - word_size);
GEN_DIN: for i in 1 to num_FFs-1 generate
    din_i: entity work.nmux21 generic map(N => word_size)
        port map(
            a => dout(i-1),
            b => parallel_in(SHAKE128_bitrate - word_size*i - 1 downto SHAKE128_bitrate - word_size*(i+1)),
            s => new_load,
            z => din(i)
        );
end generate;

GEN_FFs: for i in 0 to num_FFs-1 generate
    reg_i: entity work.reg
        generic map(N => word_size)
        port map(
            clk => clk,
            rst_n => rst_n,
            clock_en => clock_en,
            clear => clear,
            en => shift or new_load,
            d => din(i),
            q => dout(i)
        );
end generate;

with sha3_mode select num_shifts <=
    SHA3_224_words_in_bitrate when "000",
    SHA3_256_words_in_bitrate when "001",
    SHA3_384_words_in_bitrate when "010",
    SHA3_512_words_in_bitrate when "011",
    SHAKE128_words_in_bitrate when "100",
    SHAKE256_words_in_bitrate when others;

done_internal <= '1' when shift_counter = num_shifts else '0';
done <= done_internal;
serial_out <= dout(num_FFs - 1);-- we get 0,1,... in order in the output stream

end architecture rtl;