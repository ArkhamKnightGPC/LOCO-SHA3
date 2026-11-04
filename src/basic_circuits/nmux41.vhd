library ieee;
use ieee.std_logic_1164.all;

entity nmux41 is
    generic(
        N: natural := 32
    );
    port(
        a: in  std_logic_vector(N-1 downto 0);
        b: in  std_logic_vector(N-1 downto 0);
        c: in  std_logic_vector(N-1 downto 0);
        d: in  std_logic_vector(N-1 downto 0);
        s: in  std_logic_vector(1 downto 0);
        z: out std_logic_vector(N-1 downto 0)
    );
end entity nmux41;

architecture rtl of nmux41 is

signal z01, z23 : std_logic_vector(N-1 downto 0);

begin
mux_01: entity work.nmux21
    port map(
        a => a,
        b => b,
        s => s(0),
        z => z01
    );
mux_23: entity work.nmux21
    port map(
        a => c,
        b => d,
        s => s(0),
        z => z23
    );
mux_0123: entity work.nmux21
    port map(
        a => z01,
        b => z23,
        s => s(1),
        z => z
    );
end architecture rtl;