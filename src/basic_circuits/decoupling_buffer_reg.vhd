library ieee;
use ieee.std_logic_1164.all;

entity decoupling_buffer_reg is
    generic(
        N: natural := 32
    );
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        clear: in std_logic;
        en: in std_logic;
        valid_d: in std_logic;
        d: in std_logic_vector(N-1 downto 0);
        valid_q: out std_logic;
        q: out std_logic_vector(N-1 downto 0)
    );
end entity decoupling_buffer_reg;

architecture rtl of decoupling_buffer_reg is
begin
    q_ff: process(clk, rst_n)
    begin
        if rst_n='0' then
            q <= (others => '0'); --async reset
            valid_q <= '0';
        elsif rising_edge(clk) then
            if clock_en = '1' then
                if clear='1' then
                    q <= (others => '0');
                    valid_q <= '0';
                elsif en='1' then
                    q <= d;
                    valid_q <= valid_d;
                end if;
            end if;
        end if;
    end process;
end architecture;