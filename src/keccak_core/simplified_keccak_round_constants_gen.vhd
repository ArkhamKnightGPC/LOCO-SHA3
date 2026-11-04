library work;
	use work.keccak_globals.all;

library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_arith.all;

entity simplified_keccak_round_constants_gen is
port(
    round_number: in unsigned(4 downto 0);
    round_constant_signal_out    : out std_logic_vector(63 downto 0));
end simplified_keccak_round_constants_gen;

architecture rtl of simplified_keccak_round_constants_gen is
  -- INSIGHT: store only non-zero bits for each RC[i]
  -- => 7 non-zero bits (0,1,3,7,15,31,63) to store per constant instead of 64
  signal round_constant_nonzero_bits: std_logic_vector(6 downto 0);

  constant thirty_one_zeros: std_logic_vector(30 downto 0) := (others => '0');
  constant fifteen_zeros : std_logic_vector(14 downto 0) := (others => '0');
  constant seven_zeros : std_logic_vector(6 downto 0) := (others => '0');

begin

round_constants : process (round_number)
begin

case round_number is
	when "00000" => round_constant_nonzero_bits <= "0000001";
	when "00001" => round_constant_nonzero_bits <= "0011010";
	when "00010" => round_constant_nonzero_bits <= "1011110";
	when "00011" => round_constant_nonzero_bits <= "1110000";
	when "00100" => round_constant_nonzero_bits <= "0011111";
	when "00101" => round_constant_nonzero_bits <= "0100001";
	when "00110" => round_constant_nonzero_bits <= "1111001";
	when "00111" => round_constant_nonzero_bits <= "1010101";
	when "01000" => round_constant_nonzero_bits <= "0001110";
	when "01001" => round_constant_nonzero_bits <= "0001100";
	when "01010" => round_constant_nonzero_bits <= "0110101";
	when "01011" => round_constant_nonzero_bits <= "0100110";
	when "01100" => round_constant_nonzero_bits <= "0111111";
	when "01101" => round_constant_nonzero_bits <= "1001111";
	when "01110" => round_constant_nonzero_bits <= "1011101";
	when "01111" => round_constant_nonzero_bits <= "1010011";
	when "10000" => round_constant_nonzero_bits <= "1010010";
	when "10001" => round_constant_nonzero_bits <= "1001000";
	when "10010" => round_constant_nonzero_bits <= "0010110";
	when "10011" => round_constant_nonzero_bits <= "1100110";
	when "10100" => round_constant_nonzero_bits <= "1111001";
	when "10101" => round_constant_nonzero_bits <= "1011000";
	when "10110" => round_constant_nonzero_bits <= "0100001";
	when "10111" => round_constant_nonzero_bits <= "1110100";
	when others => round_constant_nonzero_bits <= (others => '0');
end case;

end process round_constants;

round_constant_signal_out <= round_constant_nonzero_bits(6) & thirty_one_zeros
							& round_constant_nonzero_bits(5) & fifteen_zeros
							& round_constant_nonzero_bits(4) & seven_zeros
							& round_constant_nonzero_bits(3) & "000"
							& round_constant_nonzero_bits(2) & "0"
							& round_constant_nonzero_bits(1)
							& round_constant_nonzero_bits(0);
end rtl;
