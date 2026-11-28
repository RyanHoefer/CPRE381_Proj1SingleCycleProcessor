library ieee;
use ieee.std_logic_1164.all;

entity IF_ID is
  port (
    i_clk         : in  std_logic;
    i_rst         : in  std_logic;
    i_stall       : in  std_logic;
    i_flush       : in  std_logic;
    i_instruction : in  std_logic_vector(31 downto 0);
    i_pc          : in  std_logic_vector(31 downto 0);
    i_pc_plus4    : in  std_logic_vector(31 downto 0);

    o_instruction : out std_logic_vector(31 downto 0);
    o_pc          : out std_logic_vector(31 downto 0);
    o_pc_plus4    : out std_logic_vector(31 downto 0)
  );
end entity IF_ID;

architecture rtl of IF_ID is
  constant NOP : std_logic_vector(31 downto 0) := x"00000013";
begin
  process (i_clk, i_rst)
  begin
    if i_rst = '1' then
      o_instruction <= NOP;
      o_pc          <= (others => '0');
      o_pc_plus4    <= (others => '0');
    elsif rising_edge(i_clk) then
      if i_flush = '1' then
        o_instruction <= NOP;
        o_pc          <= (others => '0');
        o_pc_plus4    <= (others => '0');
      elsif i_stall = '0' then
        o_instruction <= i_instruction;
        o_pc          <= i_pc;
        o_pc_plus4    <= i_pc_plus4;
      end if;
    end if;
  end process;
end architecture rtl;