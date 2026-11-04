library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity array_to_state is
    port(
        array_of_bits: in k_state;
        state: out std_logic_vector(SHA3_state_width-1 downto 0)
    );
end entity array_to_state;

architecture rtl of array_to_state is
    signal lanes: sha3_lanes_array;
    signal planes: sha3_planes_array;
begin

l0: for y in 0 to 4 generate
    l1: for x in 0 to 4 generate
        lanes(y)(x) <=
            array_of_bits(y)(x)(63) & array_of_bits(y)(x)(62) & array_of_bits(y)(x)(61) & array_of_bits(y)(x)(60) & array_of_bits(y)(x)(59) &
            array_of_bits(y)(x)(58) & array_of_bits(y)(x)(57) & array_of_bits(y)(x)(56) & array_of_bits(y)(x)(55) & array_of_bits(y)(x)(54) &
            array_of_bits(y)(x)(53) & array_of_bits(y)(x)(52) & array_of_bits(y)(x)(51) & array_of_bits(y)(x)(50) & array_of_bits(y)(x)(49) &
            array_of_bits(y)(x)(48) & array_of_bits(y)(x)(47) & array_of_bits(y)(x)(46) & array_of_bits(y)(x)(45) & array_of_bits(y)(x)(44) &
            array_of_bits(y)(x)(43) & array_of_bits(y)(x)(42) & array_of_bits(y)(x)(41) & array_of_bits(y)(x)(40) & array_of_bits(y)(x)(39) &
            array_of_bits(y)(x)(38) & array_of_bits(y)(x)(37) & array_of_bits(y)(x)(36) & array_of_bits(y)(x)(35) & array_of_bits(y)(x)(34) &
            array_of_bits(y)(x)(33) & array_of_bits(y)(x)(32) & array_of_bits(y)(x)(31) & array_of_bits(y)(x)(30) & array_of_bits(y)(x)(29) &
            array_of_bits(y)(x)(28) & array_of_bits(y)(x)(27) & array_of_bits(y)(x)(26) & array_of_bits(y)(x)(25) & array_of_bits(y)(x)(24) &
            array_of_bits(y)(x)(23) & array_of_bits(y)(x)(22) & array_of_bits(y)(x)(21) & array_of_bits(y)(x)(20) & array_of_bits(y)(x)(19) &
            array_of_bits(y)(x)(18) & array_of_bits(y)(x)(17) & array_of_bits(y)(x)(16) & array_of_bits(y)(x)(15) & array_of_bits(y)(x)(14) &
            array_of_bits(y)(x)(13) & array_of_bits(y)(x)(12) & array_of_bits(y)(x)(11) & array_of_bits(y)(x)(10) & array_of_bits(y)(x)(9) &
            array_of_bits(y)(x)(8)  & array_of_bits(y)(x)(7)  & array_of_bits(y)(x)(6)  & array_of_bits(y)(x)(5)  & array_of_bits(y)(x)(4) &
            array_of_bits(y)(x)(3)  & array_of_bits(y)(x)(2)  & array_of_bits(y)(x)(1)  & array_of_bits(y)(x)(0);
    end generate;
    planes(y) <= lanes(y)(4) & lanes(y)(3) & lanes(y)(2) & lanes(y)(1) & lanes(y)(0);
end generate;

state <= planes(4) & planes(3) & planes(2) & planes(1) & planes(0);
end architecture rtl;
