module slave(
input  logic clk,
input  logic scl,
input  logic rst,
inout  wire sda
);

// flipflop para metaestabilidad
logic sda_1, sda_2, sda_3;
logic scl_1, scl_2, scl_3;
logic pos_scl;
logic neg_scl;
logic sda_oe;
logic [2:0] count_bit;
assign pos_scl = scl_2 && ~scl_3;
assign neg_scl = ~scl_2 && scl_3;


logic [7:0] data_dir;// registro don de se guarda la direccion eviada por el master para ser comparada
localparam logic [6:0] dir    = 7'b0000011; // direccion del slave(direccion de nuestro modulo)
localparam logic [7:0] data_i = 8'b10101010;// datos que enviara nuestro modulo 

typedef enum logic [2:0] {
    ESPERA,
    FRAME_DIR,
    ACK_1,
    RW,
    FRAME_OUT,
    FRAME_IN,
    STOP
} state_t;

state_t state, next_state;

assign sda = (sda_oe) ? 1'b0 : 1'bz;

// logica secuancial para metastabilidad
always_ff @(posedge clk or negedge) begin
if(rst)begin
    sda_1 <=0;
    sda_2 <= 0;
    sda_3 <= 0;

    scl_1 <= 0;
    scl_2 <= 0;
    scl_3 <= 0;
end
else begin
    sda_1 <= sda;
    sda_2 <= sda_1;
    sda_3 <= sda_2;

    scl_1 <= scl;
    scl_2 <= scl_1;
    scl_3 <= scl_2;
end
end
//logica de trancicion de estados
always_ff @(posedge clk or negedge rst)begin
if(!rst)
state<= ESPERA;
else 
state<= next_state;

end

// maquina de estados
always_comb
begin
case(state)
    ESPERA:begin
    sda_oe = '0;
    if(~sda_2 && sda_3 && ~scl_2 && ~scl_3)begin
    next_state = FRAME_DIR;end
    end
    
    
 
    FRAME_DIR:begin
    sda_oe ='0;
    if(count_bit == 3'd8)
    next_state = ACK_1;
    else 
    next_state<= STOP;
    end
    
    
    ACK_1: begin
    if(dir ==data_dir[7:1] )begin
    sda_oe = 1;
    next_state = RW;end
    else begin
    sda_oe = 0;
    next_state = STOP; end
    end 
    
    RW: begin
    sda_oe = 0;
    if(data_dir[0] == 1'b1)begin
    next_state = FRAME_IN;
    else 
    next_state = FRAME_OUT;
    
    end
    FRAME_IN: begin
    if(count_bit == 3'd8)
    next_state = STOP;
   
    end
    
    
    FRAME_OUT:begin
    if(count_bit == 3'd8)
    next_state = STOP;
    end
    
    STOP:begin
    next_state = ESPERA;
    
    end

endcase

end

// conntador de bit 
always_ff @(posedge clk or negedge rst) begin

    if(!rst)
        count_bit <= '0;

    else if(state != FRAME_DIR && state != FRAME_OUT && state != FRAME_IN)
        count_bit <= '0;

    else if(count_bit == 3'd8)
        count_bit <= '0;

    else if(pos_scl)
        count_bit <= count_bit + 1'b1;

end
// almacenar datos con un shit register
always_ff @(posedge clk or negedge rst) begin
if(!rst || state == STOP)
data_dir <= '0;
else
 begin if(state == FRAME_DIR)
data_dir <= {data_dit[6:0],sda};

end
end


endmodule 
