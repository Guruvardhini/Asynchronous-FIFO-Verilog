# Clean and compile
vlib work
vmap work work
vdel -all
vlog -sv design.sv
vlog -sv tb.sv

vsim top

add wave -r *

run -all

