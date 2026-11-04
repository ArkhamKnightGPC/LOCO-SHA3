library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_misc.all;
use ieee.std_logic_arith.all;

library work;

package sha3_globals is

-- bitrate r
constant SHA3_224_bitrate : integer := 1152;
constant SHA3_256_bitrate : integer := 1088;
constant SHA3_384_bitrate : integer := 832;
constant SHA3_512_bitrate : integer := 576;
constant SHAKE128_bitrate : integer := 1344;
constant SHAKE256_bitrate : integer := 1088;
-- capacity c
constant SHA3_224_capacity : integer := 448;
constant SHA3_256_capacity : integer := 512;
constant SHA3_384_capacity : integer := 768;
constant SHA3_512_capacity : integer := 1024;
constant SHAKE128_capacity: integer := 256;
constant SHAKE256_capacity: integer := 512;
-- keccak state width b = r + c
constant SHA3_state_width : integer := 1600;

-- keccak permutation stage parameters (word size = 64)
constant SHA3_words_in_state : integer := 25;
type sha3_row is array (0 to 4) of std_logic_vector(63 downto 0);
type sha3_lanes_array is array (0 to 4) of sha3_row;
type sha3_planes_array is array (0 to 4) of std_logic_vector(319 downto 0);

end package;