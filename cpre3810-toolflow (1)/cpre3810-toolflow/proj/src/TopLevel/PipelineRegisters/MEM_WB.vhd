library ieee;
use ieee.std_logic_1164.all;

entity MEM_WB is
  port (
    i_clk, i_rst, i_stall, i_flush : in std_logic;

    i_alu_result, i_load_data, i_immediate : in std_logic_vector(31 downto 0);
    i_pc_plus4, i_pc_plus_imm              : in std_logic_vector(31 downto 0);
    i_rd                                 : in std_logic_vector(4 downto 0);
    i_reg_write                          : in std_logic;
    i_result_src                         : in std_logic_vector(2 downto 0);
    i_halt                               : in std_logic;

    o_alu_result, o_load_data, o_immediate : out std_logic_vector(31 downto 0);
    o_pc_plus4, o_pc_plus_imm              : out std_logic_vector(31 downto 0);
    o_rd                                 : out std_logic_vector(4 downto 0);
    o_reg_write                          : out std_logic;
    o_result_src                         : out std_logic_vector(2 downto 0);
    o_halt                               : out std_logic
  );
end entity MEM_WB;

architecture rtl of MEM_WB is
begin
  process (i_clk, i_rst)
    procedure clear_stage is
    begin
      o_alu_result  <= (others => '0');
      o_load_data   <= (others => '0');
      o_immediate   <= (others => '0');
      o_pc_plus4    <= (others => '0');
      o_pc_plus_imm <= (others => '0');
      o_rd         <= (others => '0');
      o_reg_write   <= '0';
      o_result_src  <= (others => '0');
      o_halt        <= '0';
    end procedure clear_stage;
  begin
    if i_rst = '1' then
      clear_stage;
    elsif rising_edge(i_clk) then
      if i_flush = '1' then
        clear_stage;
      elsif i_stall = '0' then
        o_alu_result  <= i_alu_result;
        o_load_data   <= i_load_data;
        o_immediate   <= i_immediate;
        o_pc_plus4    <= i_pc_plus4;
        o_pc_plus_imm <= i_pc_plus_imm;
        o_rd         <= i_rd;
        o_reg_write   <= i_reg_write;
        o_result_src  <= i_result_src;
        o_halt        <= i_halt;
      end if;
    end if;
  end process;
end architecture rtl;