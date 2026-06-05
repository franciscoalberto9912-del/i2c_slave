`timescale 1ns/1ps

module tb;

logic clk;
logic scl;
logic rst;

logic sda_master;
logic sda_master_oe;

wire sda;

// Open Drain
assign sda = (sda_master_oe) ? sda_master : 1'bz;

slave dut(
    .clk(clk),
    .scl(scl),
    .rst(rst),
    .sda(sda)
);
// Generar archivo VCD para GTKWave
initial begin
    $dumpfile("waves.vcd");
    $dumpvars(0, tb);
end
// Clock interno FPGA
initial begin
    clk = 0;
    forever #10 clk = ~clk;   // 50 MHz
end

// Tarea para enviar un bit
task send_bit(input logic bit_value);
begin
    scl = 0;
    sda_master = bit_value;
    sda_master_oe = 1;
    #100;

    scl = 1;
    #100;

    scl = 0;
    #100;
end
endtask

// START
task start_condition;
begin
    sda_master = 1;
    sda_master_oe = 1;
    scl = 1;
    #100;

    sda_master = 0;
    #100;

    scl = 0;
    #100;
end
endtask

// STOP
task stop_condition;
begin
    sda_master = 0;
    sda_master_oe = 1;

    scl = 1;
    #100;

    sda_master = 1;
    #100;
end
endtask

// Leer ACK
task read_ack;
begin
    scl = 0;

    sda_master_oe = 0; // liberar SDA

    #100;

    scl = 1;
    #100;

    $display("ACK=%b tiempo=%0t",sda,$time);

    scl = 0;
    #100;
end
endtask

initial begin

    rst = 0;
    scl = 1;

    sda_master = 1;
    sda_master_oe = 1;

    #500;

    rst = 1;

    #500;

   
    // START
    
    start_condition();

   
    // Dirección 0000011 + RW=0
   

    send_bit(0);
    send_bit(0);
    send_bit(0);
    send_bit(0);
    send_bit(0);
    send_bit(1);
    send_bit(1);
    send_bit(0);

    read_ack();

    
    // Dato 10101010
  
    send_bit(1);
    send_bit(0);
    send_bit(1);
    send_bit(0);
    send_bit(1);
    send_bit(0);
    send_bit(1);
    send_bit(0);

    read_ack();

    // STOP
   

    stop_condition();

    #1000;

    $finish;

end

endmodule
