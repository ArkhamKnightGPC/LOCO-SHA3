library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity state_to_array is
    port(
        state: in std_logic_vector(SHA3_state_width-1 downto 0);
        array_of_bits: out k_state
    );
end entity state_to_array;

architecture rtl of state_to_array is
begin
-- Convert state to array of bits representation S[1600] -> A[5][5][64]
l0: for y in 0 to 4 generate
    l1: for x in 0 to 4 generate
        l2: for z in 0 to 63 generate
            array_of_bits(y)(x)(z) <= state(64*(5*y+x) + z);
        end generate;
    end generate;
end generate;
end architecture rtl;