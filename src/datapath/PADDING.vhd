library work;
use work.keccak_globals.all;
use work.sha3_globals.all;

library ieee;
use ieee.std_logic_1164.all;

entity PADDING is
    port(
        sha3_mode: in std_logic_vector(2 downto 0);
        valid_message_block: in std_logic;
        message_block_length: in integer range 0 to SHAKE128_bitrate;
        unpadded_message_block: in std_logic_vector(SHAKE128_bitrate-1 downto 0);
        padded_message_block: out std_logic_vector(SHAKE128_bitrate-1 downto 0)
    );
end entity PADDING;

architecture rtl of PADDING is

signal needs_padding: std_logic;
signal in_message_block, last_padding_bit, is_last_bit: std_logic_vector(SHAKE128_bitrate-1 downto 0);

begin

needs_padding <= '1' when (
    (sha3_mode="000" and message_block_length < SHA3_224_bitrate)
    or (sha3_mode="001" and message_block_length < SHA3_256_bitrate)
    or (sha3_mode="010" and message_block_length < SHA3_384_bitrate)
    or (sha3_mode="011" and message_block_length < SHA3_512_bitrate)
    or (sha3_mode="100" and message_block_length < SHAKE128_bitrate)
    or (sha3_mode="101" and message_block_length < SHAKE256_bitrate)
    ) else '0';

compute_padded_message: for i in 0 to SHAKE128_bitrate-1 generate
    is_last_bit(i) <= '1' when (
        (sha3_mode="000" and i=SHA3_224_bitrate-1)
        or (sha3_mode="001" and i=SHA3_256_bitrate-1)
        or (sha3_mode="010" and i=SHA3_384_bitrate-1)
        or (sha3_mode="011" and i=SHA3_512_bitrate-1)
        or (sha3_mode="100" and i=SHAKE128_bitrate-1)
        or (sha3_mode="101" and i=SHAKE256_bitrate-1)
    ) else '0';
    in_message_block(i) <= '1' when i < message_block_length else '0';
    last_padding_bit(i) <= needs_padding and is_last_bit(i);

    padded_message_block(i) <= (unpadded_message_block(i) and in_message_block(i)) or last_padding_bit(i);
end generate;

end architecture rtl;