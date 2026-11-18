library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity indexed_FF_chain is
    generic(
        word_size: natural := 64
    );
    port(
        clk : in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear_all: in std_logic;
        clear_between_blocks: in std_logic;
        FF_select: in integer;
        din: in std_logic_vector(word_size-1 downto 0);
        parallel_out: out std_logic_vector(SHAKE128_bitrate-1 downto 0)
    );
end entity indexed_FF_chain;

architecture rtl of indexed_FF_chain is

constant num_FFs: natural := SHAKE128_bitrate/word_size; -- use enough registers to accomodate both SHAKE128 and SHAKE256

type reg_array is array (integer range <>) of std_logic_vector(word_size-1 downto 0);
signal dout: reg_array(num_FFs-1 downto 0);
signal FF_en, clear: std_logic_vector(num_FFs-1 downto 0);

begin

GEN_FFs: for i in 0 to num_FFs-1 generate
    FF_en(i) <= '1' when FF_select=i else '0';
    clear(i) <= clear_all when i=0 else (clear_all or clear_between_blocks);
    reg_i: entity work.reg
        generic map(N => word_size)
        port map(
            clk => clk,
            rst_n => rst_n,
            clock_en => clock_en,
            clear => clear(i),
            en => FF_en(i),
            d => din,
            q => dout(i)
        );
    parallel_out(word_size*i + word_size-1 downto word_size*i) <= dout(i);
end generate;

end architecture;