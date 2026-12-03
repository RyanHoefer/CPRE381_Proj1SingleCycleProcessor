
-------------------------------------------------------------------------
-- Henry Duwe
-- Department of Electrical and Computer Engineering
-- Iowa State University
-------------------------------------------------------------------------

-- RISCV_Processor.vhd
-------------------------------------------------------------------------
-- DESCRIPTION: This file contains a skeleton of a RISCV_Processor
-- implementation.
--
-- 01/29/2019 by H3::Design created.
-- 04/10/2025 by AP::Coverted to RISC-V.
-- 02/19/2026 by H3::Renamed PC and handled OVFL
-------------------------------------------------------------------------

library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

library work;
use work.RISCV_types.all;
use work.mux_types.input_array;

entity RISCV_Processor is
  generic(N : integer := DATA_WIDTH);
  port(
       iCLK      : in std_logic;
       iRST      : in std_logic;
       iInstLd   : in std_logic;
       iInstAddr : in std_logic_vector(N-1 downto 0);
       iInstExt  : in std_logic_vector(N-1 downto 0);
       oALUOut   : out std_logic_vector(N-1 downto 0)
  );
end RISCV_Processor;

architecture structureTopLevel of RISCV_Processor is

  -- Required data memory signals
  signal s_DMemWr   : std_logic;
  signal s_DMemAddr : std_logic_vector(N-1 downto 0);
  signal s_DMemData : std_logic_vector(N-1 downto 0);
  signal s_DMemBE   : std_logic_vector(3 downto 0);
  signal s_DMemOut  : std_logic_vector(N-1 downto 0);

  -- Required register file signals
  signal s_RegWr     : std_logic;
  signal s_RegWrAddr : std_logic_vector(4 downto 0);
  signal s_RegWrData : std_logic_vector(N-1 downto 0);

  -- Required instruction memory signals
  signal s_IMemAddr : std_logic_vector(N-1 downto 0);
  signal s_PC       : std_logic_vector(N-1 downto 0);
  signal s_Inst     : std_logic_vector(N-1 downto 0);

  -- Required halt signal
  signal s_Halt : std_logic;

  -- Required overflow signal
  signal s_Ovfl : std_logic;

  component mem is
    generic(
      ADDR_WIDTH : integer;
      DATA_WIDTH : integer
    );
    port(
      clk  : in std_logic;
      addr : in std_logic_vector((ADDR_WIDTH-1) downto 0);
      data : in std_logic_vector((DATA_WIDTH-1) downto 0);
      be   : in std_logic_vector(3 downto 0);
      we   : in std_logic := '1';
      q    : out std_logic_vector((DATA_WIDTH-1) downto 0)
    );
  end component;

  -- Tariq: Updated the Control Unit interface to include
  -- the new ALU, memory size, and shift control signals.
  component ControlUnit is
    port(
      i_Instruction    : in std_logic_vector(31 downto 0);
      o_ALUSrc         : out std_logic;
      o_ALUControl     : out std_logic;
      o_ImmType        : out std_logic_vector(2 downto 0);
      o_ResultSrc      : out std_logic_vector(2 downto 0);
      o_MemWrite       : out std_logic;
      o_RegWrite       : out std_logic;
      o_sign           : out std_logic;
      o_selectDataSize : out std_logic_vector(1 downto 0);
      o_selectAluOut   : out std_logic_vector(2 downto 0);
      o_dir            : out std_logic;
      o_arith                : out std_logic;
      o_uses_rs1             : out std_logic;
      o_uses_rs2             : out std_logic;
      o_needs_operands_in_id : out std_logic;
      o_halt                 : out std_logic
    );
  end component;

  component FetchModule is
    generic(N : integer := 32);
    port(
      i_stall          : in std_logic;
      i_rs1_data       : in std_logic_vector(31 downto 0);
      i_rs2_data       : in std_logic_vector(31 downto 0);
      i_instruction    : in std_logic_vector(31 downto 0);
      pc_addr_imm      : in std_logic_vector(31 downto 0);
      i_instruction_pc : in std_logic_vector(31 downto 0);
      CLK              : in std_logic;
      reset            : in std_logic;
      o_pc             : out std_logic_vector(31 downto 0);
      o_pc_plus4       : out std_logic_vector(31 downto 0);
      o_pc_plus_imm    : out std_logic_vector(31 downto 0);
      o_redirect       : out std_logic
    );
  end component;

  component register_file is
    generic(N : integer := 32);
    port(
      i_r1          : in std_logic_vector(4 downto 0);
      i_r2          : in std_logic_vector(4 downto 0);
      i_w           : in std_logic_vector(4 downto 0);
      i_writeData   : in std_logic_vector(31 downto 0);
      i_writeEnable : in std_logic;
      CLK           : in std_logic;
      o_data1       : out std_logic_vector(31 downto 0);
      o_data2       : out std_logic_vector(31 downto 0)
    );
  end component;

    component mux_32t1 is
    port (
      D_IN    : in  input_array;
      SEL     : in  std_logic_vector(4 downto 0);
      MUX_OUT : out std_logic_vector(31 downto 0)
    );
  end component;

  component mux2t1_N is
    generic (N : integer := 16);
    port (
      i_S          : in  std_logic;
      i_D0, i_D1  : in  std_logic_vector(N-1 downto 0);
      o_O          : out std_logic_vector(N-1 downto 0)
    );
  end component;

  component invg is
    port (i_A : in std_logic; o_F : out std_logic);
  end component;

  component andg2 is
    port (i_A, i_B : in std_logic; o_F : out std_logic);
  end component;

  component org2 is
    port (i_A, i_B : in std_logic; o_F : out std_logic);
  end component;

  signal s_NotInstLd, s_RegFileClk : std_logic;

  component ImmediateGenerator is
    port(
      i_Instruction : in std_logic_vector(31 downto 0);
      i_ImmType     : in std_logic_vector(2 downto 0);
      o_Immediate   : out std_logic_vector(31 downto 0)
    );
  end component;

  component ALU is
    generic(N : integer := 32);
    port(
      rs1            : in std_logic_vector(N-1 downto 0);
      rs2            : in std_logic_vector(N-1 downto 0);
      i_imm          : in std_logic_vector(N-1 downto 0);
      i_selectOutput : in std_logic_vector(2 downto 0);
      i_aluSrc       : in std_logic;
      i_addSub       : in std_logic;
      i_unsigned     : in std_logic;
      i_dir          : in std_logic;
      i_arith        : in std_logic;
      alu_out        : out std_logic_vector(N-1 downto 0)
    );
  end component;

  component LoadFormatter is
    port(
      i_memData    : in std_logic_vector(31 downto 0);
      i_addr       : in std_logic_vector(1 downto 0);
      i_dataSize   : in std_logic_vector(1 downto 0);
      i_sign       : in std_logic;
      o_loadData   : out std_logic_vector(31 downto 0)
    );
  end component;

  component StoreFormatter is
    port(
      i_rs2Data     : in std_logic_vector(31 downto 0);
      i_addr        : in std_logic_vector(1 downto 0);
      i_dataSize    : in std_logic_vector(1 downto 0);
      o_storeData   : out std_logic_vector(31 downto 0);
      o_byteEnable  : out std_logic_vector(3 downto 0)
    );
  end component;

  signal ALUSrc, ALUControl : std_logic;
  signal ImmType, s_selectAluOut : std_logic_vector(2 downto 0);
  signal s_rs1, s_rs2 : std_logic_vector(4 downto 0);
  signal ResultSrc : std_logic_vector(2 downto 0);

  signal s_selectDataSize : std_logic_vector(1 downto 0);
  signal s_sign, s_dir, s_arith, s_unsigned : std_logic;

  signal pc_addr_imm, PCPlusFour,
         writeData, readData1, readData2,
         aluResult, s_dataFromMemory : std_logic_vector(31 downto 0);


 component IF_ID is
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
end component IF_ID;

component ID_EX is
  port (
    i_clk, i_rst, i_stall, i_flush          : in std_logic;

    i_read_data1, i_read_data2, i_immediate : in std_logic_vector(31 downto 0);
    i_pc_plus4, i_pc_plus_imm               : in std_logic_vector(31 downto 0);
    i_rd                                  : in std_logic_vector(4 downto 0);
    i_alu_src, i_alu_control               : in std_logic;
    i_select_alu_out                      : in std_logic_vector(2 downto 0);
    i_sign, i_dir, i_arith                 : in std_logic;
    i_mem_write                           : in std_logic;
    i_select_data_size                    : in std_logic_vector(1 downto 0);
    i_reg_write                           : in std_logic;
    i_result_src                          : in std_logic_vector(2 downto 0);
    i_halt                                : in std_logic;
    i_rs1, i_rs2                          : in  std_logic_vector(4 downto 0);
    i_uses_rs1, i_uses_rs2                : in  std_logic;

    o_read_data1, o_read_data2, o_immediate : out std_logic_vector(31 downto 0);
    o_pc_plus4, o_pc_plus_imm               : out std_logic_vector(31 downto 0);
    o_rd                                  : out std_logic_vector(4 downto 0);
    o_alu_src, o_alu_control               : out std_logic;
    o_select_alu_out                      : out std_logic_vector(2 downto 0);
    o_sign, o_dir, o_arith                 : out std_logic;
    o_mem_write                           : out std_logic;
    o_select_data_size                    : out std_logic_vector(1 downto 0);
    o_reg_write                           : out std_logic;
    o_result_src                          : out std_logic_vector(2 downto 0);
    o_halt                                : out std_logic;
    o_rs1, o_rs2                         : out std_logic_vector(4 downto 0);
    o_uses_rs1, o_uses_rs2                : out std_logic
  );
end component ID_EX;

component EX_MEM is
  port (
    i_clk, i_rst, i_stall, i_flush          : in std_logic;

    i_alu_result, i_store_data, i_immediate : in std_logic_vector(31 downto 0);
    i_pc_plus4, i_pc_plus_imm               : in std_logic_vector(31 downto 0);
    i_rd                                   : in std_logic_vector(4 downto 0);
    i_mem_write                            : in std_logic;
    i_select_data_size                     : in std_logic_vector(1 downto 0);
    i_sign, i_reg_write                     : in std_logic;
    i_result_src                           : in std_logic_vector(2 downto 0);
    i_halt                                 : in std_logic;

    o_alu_result, o_store_data, o_immediate : out std_logic_vector(31 downto 0);
    o_pc_plus4, o_pc_plus_imm               : out std_logic_vector(31 downto 0);
    o_rd                                   : out std_logic_vector(4 downto 0);
    o_mem_write                            : out std_logic;
    o_select_data_size                     : out std_logic_vector(1 downto 0);
    o_sign, o_reg_write                     : out std_logic;
    o_result_src                           : out std_logic_vector(2 downto 0);
    o_halt                                 : out std_logic
  );
end component EX_MEM;

component MEM_WB is
  port (
    i_clk, i_rst, i_stall, i_flush         : in std_logic;

    i_alu_result, i_load_data, i_immediate : in std_logic_vector(31 downto 0);
    i_pc_plus4, i_pc_plus_imm              : in std_logic_vector(31 downto 0);
    i_rd                                  : in std_logic_vector(4 downto 0);
    i_reg_write                           : in std_logic;
    i_result_src                          : in std_logic_vector(2 downto 0);
    i_halt                                : in std_logic;

    o_alu_result, o_load_data, o_immediate : out std_logic_vector(31 downto 0);
    o_pc_plus4, o_pc_plus_imm              : out std_logic_vector(31 downto 0);
    o_rd                                  : out std_logic_vector(4 downto 0);
    o_reg_write                           : out std_logic;
    o_result_src                          : out std_logic_vector(2 downto 0);
    o_halt                                : out std_logic
  );
end component MEM_WB;

  component HazardDetectionUnit is
    port (
      i_id_rs1, i_id_rs2        : in  std_logic_vector(4 downto 0);
      i_id_uses_rs1             : in  std_logic;
      i_id_uses_rs2             : in  std_logic;
      i_id_needs_operands_in_id : in  std_logic;
      i_ex_rd                  : in  std_logic_vector(4 downto 0);
      i_ex_reg_write           : in  std_logic;
      i_ex_result_src          : in  std_logic_vector(2 downto 0);
      i_mem_rd                 : in  std_logic_vector(4 downto 0);
      i_mem_reg_write          : in  std_logic;
      o_stall_id               : out std_logic
    );
  end component;

  component ForwardingUnit is
    port (
      i_ex_rs1, i_ex_rs2       : in  std_logic_vector(4 downto 0);
      i_ex_uses_rs1            : in  std_logic;
      i_ex_uses_rs2            : in  std_logic;
      i_mem_rd                : in  std_logic_vector(4 downto 0);
      i_mem_reg_write          : in  std_logic;
      i_mem_result_src         : in  std_logic_vector(2 downto 0);
      i_wb_rd                 : in  std_logic_vector(4 downto 0);
      i_wb_reg_write           : in  std_logic;
      o_forward_a, o_forward_b : out std_logic_vector(1 downto 0)
    );
  end component;

  component mux4t1_N is
  generic (N : integer := 16);
    port (
      i_S                   : in  std_logic_vector(1 downto 0);
      i_D0, i_D1, i_D2, i_D3 : in  std_logic_vector(N-1 downto 0);
      o_O                   : out std_logic_vector(N-1 downto 0)
    );
  end component;

  signal s_EX_rs1_value, s_EX_rs2_value : std_logic_vector(31 downto 0);

  signal s_ForwardA, s_ForwardB : std_logic_vector(1 downto 0);
  signal s_MEM_ForwardValue : std_logic_vector(31 downto 0);

  signal s_Stall_ID : std_logic;
  signal s_ID_UsesRS1, s_ID_UsesRS2 : std_logic;

  -- =============================================================
  -- PART 2: Software-scheduled pipeline CONTROL declarations
  -- =============================================================

  -- Decode-stage WFI detection (eventually carried to WB)
  signal ID_Halt : std_logic;


  -- ID/EX: controls needed in EX, MEM, and WB (16 bits)
  signal ID_EX_ALUSrc         : std_logic;
  signal ID_EX_ALUControl     : std_logic;
  signal ID_EX_selectAluOut   : std_logic_vector(2 downto 0);
  signal ID_EX_sign           : std_logic;
  signal ID_EX_dir            : std_logic;
  signal ID_EX_arith          : std_logic;
  signal ID_EX_MemWrite       : std_logic;
  signal ID_EX_selectDataSize : std_logic_vector(1 downto 0);
  signal ID_EX_RegWrite       : std_logic;
  signal ID_EX_ResultSrc      : std_logic_vector(2 downto 0);
  signal ID_EX_Halt           : std_logic;

  -- EX/MEM: controls needed in MEM and WB (9 bits)
  signal EX_MEM_MemWrite       : std_logic;
  signal EX_MEM_selectDataSize : std_logic_vector(1 downto 0);
  signal EX_MEM_sign           : std_logic;
  signal EX_MEM_RegWrite       : std_logic;
  signal EX_MEM_ResultSrc      : std_logic_vector(2 downto 0);
  signal EX_MEM_Halt           : std_logic;

  -- MEM/WB: controls needed in WB (5 bits)
  signal MEM_WB_RegWrite  : std_logic;
  signal MEM_WB_ResultSrc : std_logic_vector(2 downto 0);
  signal MEM_WB_Halt      : std_logic;

  -- =============================================================
  -- PART 2: ID/EX datapath register declarations
  -- =============================================================
  signal ID_EX_readData1 : std_logic_vector(31 downto 0);
  signal ID_EX_readData2 : std_logic_vector(31 downto 0);
  signal ID_EX_Immediate : std_logic_vector(31 downto 0);
  signal ID_EX_rd        : std_logic_vector(4 downto 0);

  -- =============================================================
  -- PART 2: EX/MEM Datapath Register Declarations
  -- =============================================================
  signal EX_MEM_ALUResult : std_logic_vector(31 downto 0);
  signal EX_MEM_StoreData : std_logic_vector(31 downto 0);
  signal EX_MEM_Immediate : std_logic_vector(31 downto 0);
  signal EX_MEM_rd        : std_logic_vector(4 downto 0);

  -- =============================================================
  -- PART 2: MEM/WB Datapath Register Declarations
  -- =============================================================
  signal MEM_WB_ALUResult : std_logic_vector(31 downto 0);
  signal MEM_WB_LoadData  : std_logic_vector(31 downto 0);
  signal MEM_WB_Immediate : std_logic_vector(31 downto 0);
  signal MEM_WB_rd        : std_logic_vector(4 downto 0);

  -- =============================================================
  -- PART 2: IF/ID Pipeline Register Declarations
  -- =============================================================
  signal IF_ID_Instruction : std_logic_vector(31 downto 0);
  signal IF_ID_PC          : std_logic_vector(31 downto 0);
  signal IF_ID_PCPlus4     : std_logic_vector(31 downto 0);

  -- MEM-stage write enable
  signal MEM_MemWriteEnable : std_logic;

   -- Signals for decoder outputs
  signal ID_MemWrite : std_logic;
  signal ID_RegWrite : std_logic;

  -- WB-stage write enable
  signal WB_RegWriteEnable : std_logic;

  -- Tariq: Flush wrong-path instruction when ID redirects fetch
  signal s_PC_Redirect : std_logic;

  -- PC-related pipeline datapath registers
  signal ID_EX_PCPlus4     : std_logic_vector(31 downto 0);
  signal ID_EX_PCPlusImm   : std_logic_vector(31 downto 0);
  signal EX_MEM_PCPlus4    : std_logic_vector(31 downto 0);
  signal EX_MEM_PCPlusImm  : std_logic_vector(31 downto 0);
  signal MEM_WB_PCPlus4    : std_logic_vector(31 downto 0);
  signal MEM_WB_PCPlusImm  : std_logic_vector(31 downto 0);

  signal s_IF_ID_Flush : std_logic;
  signal s_ID_PCPlusImm : std_logic_vector(31 downto 0);

  signal ID_EX_rs1, ID_EX_rs2         : std_logic_vector(4 downto 0);
  signal ID_EX_usesRS1, ID_EX_usesRS2 : std_logic;

  signal s_ID_NeedsOperandsInID : std_logic;

begin

  -- ============================================================
  -- PART 2: Clocked Pipeline Control Registers
  -- ============================================================

  MEM_MemWriteEnable <= EX_MEM_MemWrite and not iInstLd;

    s_IF_ID_Flush <= '0' when iInstLd = '0' and s_PC_Redirect = '0'
                   else '1';

  IF_ID_reg : IF_ID
    port map (
      i_clk         => iCLK,
      i_rst         => iRST,
      i_stall       => s_Stall_ID,
      i_flush       => s_IF_ID_Flush,
      i_instruction => s_Inst,
      i_pc          => s_PC,
      i_pc_plus4    => PCPlusFour,
      o_instruction => IF_ID_Instruction,
      o_pc          => IF_ID_PC,
      o_pc_plus4    => IF_ID_PCPlus4
    );

  ID_EX_reg : ID_EX
    port map (
      i_clk              => iCLK,
      i_rst              => iRST,
      i_stall            => '0',
      i_flush            => s_Stall_ID,
      i_read_data1       => readData1,
      i_read_data2       => readData2,
      i_immediate        => pc_addr_imm,
      i_pc_plus4         => IF_ID_PCPlus4,
      i_pc_plus_imm      => s_ID_PCPlusImm,
      i_rd               => IF_ID_Instruction(11 downto 7),
      i_alu_src          => ALUSrc,
      i_alu_control      => ALUControl,
      i_select_alu_out   => s_selectAluOut,
      i_sign             => s_sign,
      i_dir              => s_dir,
      i_arith            => s_arith,
      i_mem_write        => ID_MemWrite,
      i_select_data_size => s_selectDataSize,
      i_reg_write        => ID_RegWrite,
      i_result_src       => ResultSrc,
      i_halt             => ID_Halt,
      i_rs1              => s_rs1,
      i_rs2              => s_rs2,
      i_uses_rs1         => s_ID_UsesRS1,
      i_uses_rs2         => s_ID_UsesRS2,
      o_read_data1       => ID_EX_readData1,
      o_read_data2       => ID_EX_readData2,
      o_immediate        => ID_EX_Immediate,
      o_pc_plus4         => ID_EX_PCPlus4,
      o_pc_plus_imm      => ID_EX_PCPlusImm,
      o_rd               => ID_EX_rd,
      o_alu_src          => ID_EX_ALUSrc,
      o_alu_control      => ID_EX_ALUControl,
      o_select_alu_out   => ID_EX_selectAluOut,
      o_sign             => ID_EX_sign,
      o_dir              => ID_EX_dir,
      o_arith            => ID_EX_arith,
      o_mem_write        => ID_EX_MemWrite,
      o_select_data_size => ID_EX_selectDataSize,
      o_reg_write        => ID_EX_RegWrite,
      o_result_src       => ID_EX_ResultSrc,
      o_halt             => ID_EX_Halt,
      o_rs1              => ID_EX_rs1,
      o_rs2              => ID_EX_rs2,
      o_uses_rs1         => ID_EX_usesRS1,
      o_uses_rs2         => ID_EX_usesRS2
    );

  EX_MEM_reg : EX_MEM
    port map (
      i_clk              => iCLK,
      i_rst              => iRST,
      i_stall            => '0',
      i_flush            => '0',
      i_alu_result       => aluResult,
      i_store_data       => s_EX_rs2_value,
      i_immediate        => ID_EX_Immediate,
      i_pc_plus4         => ID_EX_PCPlus4,
      i_pc_plus_imm      => ID_EX_PCPlusImm,
      i_rd               => ID_EX_rd,
      i_mem_write        => ID_EX_MemWrite,
      i_select_data_size => ID_EX_selectDataSize,
      i_sign             => ID_EX_sign,
      i_reg_write        => ID_EX_RegWrite,
      i_result_src       => ID_EX_ResultSrc,
      i_halt             => ID_EX_Halt,
      o_alu_result       => EX_MEM_ALUResult,
      o_store_data       => EX_MEM_StoreData,
      o_immediate        => EX_MEM_Immediate,
      o_pc_plus4         => EX_MEM_PCPlus4,
      o_pc_plus_imm      => EX_MEM_PCPlusImm,
      o_rd               => EX_MEM_rd,
      o_mem_write        => EX_MEM_MemWrite,
      o_select_data_size => EX_MEM_selectDataSize,
      o_sign             => EX_MEM_sign,
      o_reg_write        => EX_MEM_RegWrite,
      o_result_src       => EX_MEM_ResultSrc,
      o_halt             => EX_MEM_Halt
    );

  MEM_WB_reg : MEM_WB
    port map (
      i_clk         => iCLK,
      i_rst         => iRST,
      i_stall       => '0',
      i_flush       => '0',
      i_alu_result  => EX_MEM_ALUResult,
      i_load_data   => s_dataFromMemory,
      i_immediate   => EX_MEM_Immediate,
      i_pc_plus4    => EX_MEM_PCPlus4,
      i_pc_plus_imm => EX_MEM_PCPlusImm,
      i_rd          => EX_MEM_rd,
      i_reg_write   => EX_MEM_RegWrite,
      i_result_src  => EX_MEM_ResultSrc,
      i_halt        => EX_MEM_Halt,
      o_alu_result  => MEM_WB_ALUResult,
      o_load_data   => MEM_WB_LoadData,
      o_immediate   => MEM_WB_Immediate,
      o_pc_plus4    => MEM_WB_PCPlus4,
      o_pc_plus_imm => MEM_WB_PCPlusImm,
      o_rd          => MEM_WB_rd,
      o_reg_write   => MEM_WB_RegWrite,
      o_result_src  => MEM_WB_ResultSrc,
      o_halt        => MEM_WB_Halt
    );

  HazardDetection : HazardDetectionUnit
    port map (
      i_id_rs1                 => s_rs1,
      i_id_rs2                 => s_rs2,
      i_id_uses_rs1            => s_ID_UsesRS1,
      i_id_uses_rs2            => s_ID_UsesRS2,
      i_id_needs_operands_in_id => s_ID_NeedsOperandsInID,
      i_ex_rd                  => ID_EX_rd,
      i_ex_reg_write           => ID_EX_RegWrite,
      i_ex_result_src          => ID_EX_ResultSrc,
      i_mem_rd                 => EX_MEM_rd,
      i_mem_reg_write          => EX_MEM_RegWrite,
      o_stall_id               => s_Stall_ID
    );

  Forwarding : ForwardingUnit
    port map (
      i_ex_rs1         => ID_EX_rs1,
      i_ex_rs2         => ID_EX_rs2,
      i_ex_uses_rs1    => ID_EX_usesRS1,
      i_ex_uses_rs2    => ID_EX_usesRS2,
      i_mem_rd         => EX_MEM_rd,
      i_mem_reg_write  => EX_MEM_RegWrite,
      i_mem_result_src => EX_MEM_ResultSrc,
      i_wb_rd          => MEM_WB_rd,
      i_wb_reg_write   => WB_RegWriteEnable,
      o_forward_a      => s_ForwardA,
      o_forward_b      => s_ForwardB
    );

  ForwardMuxA : mux4t1_N
    generic map (N => 32)
    port map (
      i_S  => s_ForwardA,
      i_D0 => ID_EX_readData1,
      i_D1 => writeData,
      i_D2 => s_MEM_ForwardValue,
      i_D3 => (others => '0'),
      o_O  => s_EX_rs1_value
    );

  ForwardMuxB : mux4t1_N
    generic map (N => 32)
    port map (
      i_S  => s_ForwardB,
      i_D0 => ID_EX_readData2,
      i_D1 => writeData,
      i_D2 => s_MEM_ForwardValue,
      i_D3 => (others => '0'),
      o_O  => s_EX_rs2_value
    );

  -- RISC-V does not have hardware overflow detection.
  s_Ovfl <= '0';

  s_DMemWr <= MEM_MemWriteEnable;
  s_RegWr <= WB_RegWriteEnable;

  -- Connect ALU output for synthesis
  oALUOut <= aluResult;
  s_RegWrData <= writeData;

  -- WB-stage register write enable
  WB_RegWriteEnable <= MEM_WB_RegWrite and not iInstLd;

  -- Instruction memory address selection
    InstructionAddressMux : mux2t1_N
    generic map (N => 32)
    port map (
      i_S  => iInstLd,
      i_D0 => s_PC,
      i_D1 => iInstAddr,
      o_O  => s_IMemAddr
    );

  -- Tariq: Connected all new Control Unit signals
  -- to the existing processor datapath.
  instructionDecoder: ControlUnit
    port map(
      i_Instruction    => IF_ID_Instruction,
      o_ALUSrc         => ALUSrc,
      o_ALUControl     => ALUControl,
      o_ImmType        => ImmType,
      o_ResultSrc      => ResultSrc,
      o_MemWrite       => ID_MemWrite,
      o_RegWrite       => ID_RegWrite,
      o_sign           => s_sign,
      o_selectDataSize => s_selectDataSize,
      o_selectAluOut   => s_selectAluOut,
      o_dir            => s_dir,
      o_arith                => s_arith,
      o_uses_rs1             => s_ID_UsesRS1,
      o_uses_rs2             => s_ID_UsesRS2,
      o_needs_operands_in_id => s_ID_NeedsOperandsInID,
      o_halt                 => ID_Halt
    );

  -- Fetch Module
  RyanFetchModule: FetchModule
    port map(
      i_stall          => s_Stall_ID,
      i_instruction    => IF_ID_Instruction,
      i_rs1_data       => readData1,
      i_rs2_data       => readData2,
      pc_addr_imm      => pc_addr_imm,
      i_instruction_pc => IF_ID_PC,
      CLK              => iCLK,
      reset            => iRST,
      o_pc             => s_PC,
      o_pc_plus4       => PCPlusFour,
      o_pc_plus_imm    => s_ID_PCPlusImm,
      o_redirect       => s_PC_Redirect
    );

  -- Register addresses
  s_RegWrAddr <= MEM_WB_rd;
  s_rs1 <= IF_ID_Instruction(19 downto 15);
  s_rs2 <= IF_ID_Instruction(24 downto 20);

  -- Register file
  registerFile: register_file
    generic map(N => N)
    port map(
      i_r1          => s_rs1,
      i_r2          => s_rs2,
      i_w           => s_RegWrAddr,
      i_writeData   => s_RegWrData,
      i_writeEnable => WB_RegWriteEnable,
      CLK           => not iCLK,
      o_data1       => readData1,
      o_data2       => readData2
    );

  -- Immediate Generator
  immeGenerator: ImmediateGenerator
    port map(
      i_Instruction => IF_ID_Instruction,
      i_ImmType     => ImmType,
      o_Immediate   => pc_addr_imm
    );

  -- EX-stage unsigned control
  s_unsigned <= not ID_EX_sign;

  -- ALU
  ALU_inst: ALU
    generic map(N => N)
    port map(
      rs1 => s_EX_rs1_value,
      rs2 => s_EX_rs2_value,
      i_imm          => ID_EX_Immediate,
      i_selectOutput => ID_EX_selectAluOut,
      i_aluSrc       => ID_EX_ALUSrc,
      i_addSub       => ID_EX_ALUControl,
      i_unsigned     => s_unsigned,
      i_dir          => ID_EX_dir,
      i_arith        => ID_EX_arith,
      alu_out        => aluResult
    );

  -- Instruction memory
  IMem: mem
    generic map(
      ADDR_WIDTH => ADDR_WIDTH,
      DATA_WIDTH => N
    )
    port map(
      clk  => iCLK,
      addr => s_IMemAddr(11 downto 2),
      data => iInstExt,
      be   => "1111",
      we   => iInstLd,
      q    => s_Inst
    );

  -- Data memory address
  s_DMemAddr <= EX_MEM_ALUResult;

  -- Data memory
  DMem: mem
    generic map(
      ADDR_WIDTH => ADDR_WIDTH,
      DATA_WIDTH => N
    )
    port map(
      clk  => iCLK,
      addr => s_DMemAddr(11 downto 2),
      data => s_DMemData,
      be   => s_DMemBE,
      we   => MEM_MemWriteEnable,
      q    => s_DMemOut
    );

  loadFormatter_inst : LoadFormatter
    port map(
      i_memData  => s_DMemOut,
      i_addr     => EX_MEM_ALUResult(1 downto 0),
      i_dataSize => EX_MEM_selectDataSize,
      i_sign     => EX_MEM_sign,
      o_loadData => s_dataFromMemory
    );

  storeFormatter_inst : StoreFormatter
    port map(
      i_rs2Data    => EX_MEM_StoreData,
      i_addr       => EX_MEM_ALUResult(1 downto 0),
      i_dataSize   => EX_MEM_selectDataSize,
      o_storeData  => s_DMemData,
      o_byteEnable => s_DMemBE
    );

  -- Detect WFI instruction
  s_Halt <= MEM_WB_Halt;

  -- Select the MEM-stage result for forwarding
  MEM_ResultMux : mux_32t1
    port map (
      SEL => "00" & EX_MEM_ResultSrc,
      D_IN => (
        0 => EX_MEM_ALUResult,
        2 => EX_MEM_Immediate,
        3 => EX_MEM_PCPlus4,
        4 => EX_MEM_PCPlusImm,
        others => (others => '0')
      ),
      MUX_OUT => s_MEM_ForwardValue
    );

  -- Tariq: Expanded writeback to five sources
  -- for LUI, jumps, and AUIPC.
  WB_ResultMux : mux_32t1
    port map (
      SEL => "00" & MEM_WB_ResultSrc,
      D_IN => (
        0 => MEM_WB_ALUResult,
        1 => MEM_WB_LoadData,
        2 => MEM_WB_Immediate,
        3 => MEM_WB_PCPlus4,
        4 => MEM_WB_PCPlusImm,
        others => (others => '0')
      ),
      MUX_OUT => writeData
    );

end structureTopLevel;
