onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /tb_control_unit/instruction
add wave -noupdate /tb_control_unit/reg_write
add wave -noupdate /tb_control_unit/mem_read
add wave -noupdate /tb_control_unit/mem_write
add wave -noupdate /tb_control_unit/alu_src
add wave -noupdate /tb_control_unit/src_a_pc
add wave -noupdate /tb_control_unit/branch
add wave -noupdate /tb_control_unit/jump
add wave -noupdate /tb_control_unit/result_src
add wave -noupdate /tb_control_unit/imm_sel
add wave -noupdate /tb_control_unit/alu_control
add wave -noupdate /tb_control_unit/branch_funct3
add wave -noupdate /tb_control_unit/illegal
add wave -noupdate /tb_control_unit/passed
add wave -noupdate /tb_control_unit/failed
add wave -noupdate /tb_control_unit/actual
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {62639 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {0 ps} {220304 ps}
