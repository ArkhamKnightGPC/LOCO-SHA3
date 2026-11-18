library ieee;
use ieee.std_logic_1164.all;

entity rising_edge_detector is
    port(
        clk: in std_logic;
        clock_en: in std_logic;
        rst_n: in std_logic;
        sig: in std_logic;
        edge: out std_logic
    );
end entity rising_edge_detector;

architecture rtl of rising_edge_detector is

signal reg_d: std_logic;

begin

p0: process(clk, rst_n)
begin
    if rst_n = '0' then
        reg_d <= '0';
    elsif rising_edge(clk) then
        if clock_en = '1' then
            reg_d <= sig;
        end if;
    end if;
end process;

edge <= '1' when reg_d='0' and sig='1' else '0';

end architecture;