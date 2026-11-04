library ieee;
use ieee.std_logic_1164.all;

entity nmux31 is
    generic(
        N: natural := 32
    );
    port(
        a: in std_logic_vector(N-1 downto 0);
        b: in std_logic_vector(N-1 downto 0);
        c: in std_logic_vector(N-1 downto 0);
        s: in std_logic_vector(1 downto 0);
        z: out std_logic_vector(N-1 downto 0)
    );
end entity nmux31;

architecture rtl of nmux31 is
begin
    loop_mux: for i in 0 to N-1 generate
        mux_i: entity work.mux31
            port map(
                a => a(i),
                b => b(i),
                c => c(i),
                s => s,
                z => z(i)
            );
    end generate;
end architecture rtl;