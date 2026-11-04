library ieee;
use ieee.std_logic_1164.all;
entity mux21 is
    port(
        a: in  std_logic;
        b: in  std_logic;
        s: in  std_logic;
        z: out std_logic
    );
end entity mux21;

architecture rtl of mux21 is
begin
    z <= (a and (not s)) or (b and s);
end architecture rtl;