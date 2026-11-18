library work;
use work.keccak_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity k_state_pipeline_reg is
    port(
        clk: in std_logic;
        rst_n: in std_logic;
        clock_en: in std_logic;
        d: in k_state;
        q: out k_state
    );
end entity k_state_pipeline_reg;

architecture rtl of k_state_pipeline_reg is
begin

p0: process(clk, rst_n)
begin
    if rst_n = '0' then
        q <= (others => (others => (others => '0')));
    elsif rising_edge(clk) then
        if clock_en = '1' then
            q <= d;
        end if;
    end if;
end process;

end architecture;
