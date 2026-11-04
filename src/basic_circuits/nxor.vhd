library ieee;
use ieee.std_logic_1164.all;

entity nxor is
    generic(
        N: natural := 32
    );
    port(
        a: in std_logic_vector(N-1 downto 0);
        b: in std_logic_vector(N-1 downto 0);
        z: out std_logic_vector(N-1 downto 0)
    );
end entity nxor;

architecture rtl of nxor is
begin

GEN_XOR: for i in 0 to N-1 generate
  begin
    z(i) <= a(i) xor b(i);
end generate;

end architecture;