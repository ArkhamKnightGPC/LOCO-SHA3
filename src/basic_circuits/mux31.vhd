library ieee;
use ieee.std_logic_1164.all;
entity mux31 is
    port(
        a: in  std_logic;
        b: in  std_logic;
        c: in  std_logic;
        s: in  std_logic_vector(1 downto 0);
        z: out std_logic
    );
end entity mux31;

architecture rtl of mux31 is
    signal z01, z23: std_logic;
begin
    mux01: entity work.mux21 port map(
        a => a,
        b => b,
        s => s(0),
        z => z01
    );
    mux0123: entity work.mux21 port map(
        a => z01,
        b => c,
        s => s(1),
        z => z
    );
end architecture rtl;