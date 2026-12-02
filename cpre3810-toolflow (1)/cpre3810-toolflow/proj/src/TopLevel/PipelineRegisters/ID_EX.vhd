library ieee;
use ieee.std_logic_1164.all;

entity ID_EX is
  port (
    i_clk, i_rst, i_stall, i_flush : in std_logic;

    i_read_data1, i_read_data2, i_immediate : in std_logic_vector(31 downto 0);
    i_pc_plus4, i_pc_plus_imm              : in std_logic_vector(31 downto 0);
    i_rd                                 : in std_logic_vector(4 downto 0);
    i_alu_src, i_alu_control             : in std_logic;
    i_select_alu_out                     : in std_logic_vector(2 downto 0);
    i_sign, i_dir, i_arith                : in std_logic;
    i_mem_write                          : in std_logic;
    i_select_data_size                   : in std_logic_vector(1 downto 0);
    i_reg_write                          : in std_logic;
    i_result_src                         : in std_logic_vector(2 downto 0);
    i_halt                               : in std_logic;
    i_rs1, i_rs2                           : in  std_logic_vector(4 downto 0);
    i_uses_rs1, i_uses_rs2                : in  std_logic;

    o_rs1, o_rs2                         : out std_logic_vector(4 downto 0);
    o_uses_rs1, o_uses_rs2                   : out std_logic;
    o_read_data1, o_read_data2, o_immediate : out std_logic_vector(31 downto 0);
    o_pc_plus4, o_pc_plus_imm              : out std_logic_vector(31 downto 0);
    o_rd                                 : out std_logic_vector(4 downto 0);
    o_alu_src, o_alu_control             : out std_logic;
    o_select_alu_out                     : out std_logic_vector(2 downto 0);
    o_sign, o_dir, o_arith                : out std_logic;
    o_mem_write                          : out std_logic;
    o_select_data_size                   : out std_logic_vector(1 downto 0);
    o_reg_write                          : out std_logic;
    o_result_src                         : out std_logic_vector(2 downto 0);
    o_halt                               : out std_logic
  );
end entity ID_EX;

architecture rtl of ID_EX is
begin
  process (i_clk, i_rst)
    procedure clear_stage is
    begin
      o_read_data1       <= (others => '0');
      o_read_data2       <= (others => '0');
      o_immediate        <= (others => '0');
      o_pc_plus4         <= (others => '0');
      o_pc_plus_imm      <= (others => '0');
      o_rd              <= (others => '0');
      o_alu_src          <= '0';
      o_alu_control      <= '0';
      o_select_alu_out   <= (others => '0');
      o_sign             <= '0';
      o_dir              <= '0';
      o_arith            <= '0';
      o_mem_write        <= '0';
      o_select_data_size <= (others => '0');
      o_reg_write        <= '0';
      o_result_src       <= (others => '0');
      o_halt             <= '0';
      o_rs1              <= (others => '0');
      o_rs2              <= (others => '0');
      o_uses_rs1         <= '0';
      o_uses_rs2         <= '0';
    end procedure clear_stage;
  begin
    if i_rst = '1' then
      clear_stage;
    elsif rising_edge(i_clk) then
      if i_flush = '1' then
        clear_stage;
      elsif i_stall = '0' then
        o_read_data1       <= i_read_data1;
        o_read_data2       <= i_read_data2;
        o_immediate        <= i_immediate;
        o_pc_plus4         <= i_pc_plus4;
        o_pc_plus_imm      <= i_pc_plus_imm;
        o_rd              <= i_rd;
        o_alu_src          <= i_alu_src;
        o_alu_control      <= i_alu_control;
        o_select_alu_out   <= i_select_alu_out;
        o_sign             <= i_sign;
        o_dir              <= i_dir;
        o_arith            <= i_arith;
        o_mem_write        <= i_mem_write;
        o_select_data_size <= i_select_data_size;
        o_reg_write        <= i_reg_write;
        o_result_src       <= i_result_src;
        o_halt             <= i_halt;
        o_rs1              <= i_rs1;
        o_rs2              <= i_rs2;
        o_uses_rs1         <= i_uses_rs1;
        o_uses_rs2         <= i_uses_rs2;
      end if;
    end if;
  end process;
end architecture rtl;