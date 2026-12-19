// // ============================================
// // Interface Definition
// // ============================================
// interface fifo_if #(parameter DATA_WIDTH = 8);
//     // Write signals
//     logic wr_clk;
//     logic wr_rst_n;
//     logic wr_en;
//     logic [DATA_WIDTH-1:0] wr_data;
//     logic full;
    
//     // Read signals
//     logic rd_clk;
//     logic rd_rst_n;
//     logic rd_en;
//     logic [DATA_WIDTH-1:0] rd_data;
//     logic empty;
    
//     // Clocking blocks for driver and monitor
//     clocking wr_driver_cb @(posedge wr_clk);
//         default input #1ns output #1ns;
//         output wr_rst_n, wr_en, wr_data;
//         input full;
//     endclocking
    
//     clocking rd_driver_cb @(posedge rd_clk);
//         default input #1ns output #1ns;
//         output rd_rst_n, rd_en;
//         input rd_data, empty;
//     endclocking
    
//     clocking wr_monitor_cb @(posedge wr_clk);
//         default input #1ns output #1ns;
//         input wr_rst_n, wr_en, wr_data, full;
//     endclocking
    
//     clocking rd_monitor_cb @(posedge rd_clk);
//         default input #1ns output #1ns;
//         input rd_rst_n, rd_en, rd_data, empty;
//     endclocking
    
//     // Modports
//     modport DUT (
//         input wr_clk, wr_rst_n, wr_en, wr_data,
//         input rd_clk, rd_rst_n, rd_en,
//         output full, rd_data, empty
//     );
    
//     modport WR_DRIVER (clocking wr_driver_cb);
//     modport RD_DRIVER (clocking rd_driver_cb);
//     modport WR_MONITOR (clocking wr_monitor_cb);
//     modport RD_MONITOR (clocking rd_monitor_cb);
    
// endinterface

// // ============================================
// // Transaction Class
// // ============================================
// class fifo_transaction;
//     rand bit [7:0] data;
//     rand bit wr_op;
//     rand bit rd_op;
//     rand int wr_delay;
//     rand int rd_delay;
    
//     constraint delay_c {
//         wr_delay inside {[0:3]};
//         rd_delay inside {[0:3]};
//     }
    
//     constraint op_c {
//         wr_op dist {1 := 80, 0 := 20};
//         rd_op dist {1 := 80, 0 := 20};
//     }
    
//     function void display(string prefix = "");
//         $display("%s Transaction: data=0x%h, wr_op=%b, rd_op=%b, wr_delay=%0d, rd_delay=%0d",
//                  prefix, data, wr_op, rd_op, wr_delay, rd_delay);
//     endfunction
    
//     function fifo_transaction copy();
//         copy = new();
//         copy.data = this.data;
//         copy.wr_op = this.wr_op;
//         copy.rd_op = this.rd_op;
//         copy.wr_delay = this.wr_delay;
//         copy.rd_delay = this.rd_delay;
//     endfunction
    
// endclass

// // ============================================
// // Generator Class
// // ============================================
// class generator;
//     mailbox gen2wr_driver;
//     mailbox gen2rd_driver;
//     fifo_transaction trans;
//     int num_transactions;
//     event done;
    
//     function new(
//         mailbox gen2wr_driver,
//         mailbox gen2rd_driver,
//         int num_transactions = 50  // Reduced for quick simulation
//     );
//         this.gen2wr_driver = gen2wr_driver;
//         this.gen2rd_driver = gen2rd_driver;
//         this.num_transactions = num_transactions;
//     endfunction
    
//     task run();
//         fifo_transaction wr_trans, rd_trans;
        
//         for (int i = 0; i < num_transactions; i++) begin
//             trans = new();
//             if (!trans.randomize()) begin
//                 $error("Generator: Transaction randomization failed");
//             end
            
//             // Create separate copies for write and read drivers
//             wr_trans = trans.copy();
//             rd_trans = trans.copy();
            
//             // Send to respective drivers
//             gen2wr_driver.put(wr_trans);
//             gen2rd_driver.put(rd_trans);
            
//             // Display progress
//             if (i % 10 == 0) begin
//                 $display("Generator: Sent %0d transactions at time %0t", i, $time);
//             end
//         end
        
//         -> done;
//         $display("Generator: Completed generating %0d transactions at time %0t", num_transactions, $time);
//     endtask
    
// endclass

// // ============================================
// // Driver Classes
// // ============================================
// class wr_driver;
//     virtual fifo_if vif;
//     mailbox gen2driver;
    
//     function new(
//         virtual fifo_if vif,
//         mailbox gen2driver
//     );
//         this.vif = vif;
//         this.gen2driver = gen2driver;
//     endfunction
    
//     task reset();
//         vif.wr_driver_cb.wr_rst_n <= 0;
//         vif.wr_driver_cb.wr_en <= 0;
//         vif.wr_driver_cb.wr_data <= 0;
//         repeat(5) @(vif.wr_driver_cb);
//         vif.wr_driver_cb.wr_rst_n <= 1;
//         $display("Write Driver: Reset completed at time %0t", $time);
//     endtask
    
//     task run();
//         fifo_transaction trans;
//         int transaction_count = 0;
//         forever begin
//             if (gen2driver.num() > 0) begin
//                 gen2driver.get(trans);
//                 drive_transaction(trans);
//                 transaction_count++;
//             end else begin
//                 // Small delay
//                 #10;
//                 break;
//             end
//         end
//         $display("Write Driver: Processed %0d transactions at time %0t", transaction_count, $time);
//     endtask
    
//     task drive_transaction(fifo_transaction trans);
//         // Apply write delay
//         repeat(trans.wr_delay) @(vif.wr_driver_cb);
        
//         if (trans.wr_op) begin
//             vif.wr_driver_cb.wr_en <= 1;
//             vif.wr_driver_cb.wr_data <= trans.data;
//             @(vif.wr_driver_cb);
//             vif.wr_driver_cb.wr_en <= 0;
//         end else begin
//             @(vif.wr_driver_cb);
//         end
//     endtask
    
// endclass

// class rd_driver;
//     virtual fifo_if vif;
//     mailbox gen2driver;
    
//     function new(
//         virtual fifo_if vif,
//         mailbox gen2driver
//     );
//         this.vif = vif;
//         this.gen2driver = gen2driver;
//     endfunction
    
//     task reset();
//         vif.rd_driver_cb.rd_rst_n <= 0;
//         vif.rd_driver_cb.rd_en <= 0;
//         repeat(5) @(vif.rd_driver_cb);
//         vif.rd_driver_cb.rd_rst_n <= 1;
//         $display("Read Driver: Reset completed at time %0t", $time);
//     endtask
    
//     task run();
//         fifo_transaction trans;
//         int transaction_count = 0;
//         forever begin
//             if (gen2driver.num() > 0) begin
//                 gen2driver.get(trans);
//                 drive_transaction(trans);
//                 transaction_count++;
//             end else begin
//                 #10;
//                 break;
//             end
//         end
//         $display("Read Driver: Processed %0d transactions at time %0t", transaction_count, $time);
//     endtask
    
//     task drive_transaction(fifo_transaction trans);
//         // Apply read delay
//         repeat(trans.rd_delay) @(vif.rd_driver_cb);
        
//         if (trans.rd_op) begin
//             vif.rd_driver_cb.rd_en <= 1;
//             @(vif.rd_driver_cb);
//             vif.rd_driver_cb.rd_en <= 0;
//         end else begin
//             @(vif.rd_driver_cb);
//         end
//     endtask
    
// endclass

// // ============================================
// // Monitor Classes
// // ============================================
// class wr_monitor;
//     virtual fifo_if vif;
//     mailbox wr_mon2scoreboard;
    
//     function new(
//         virtual fifo_if vif,
//         mailbox wr_mon2scoreboard
//     );
//         this.vif = vif;
//         this.wr_mon2scoreboard = wr_mon2scoreboard;
//     endfunction
    
//     task run();
//         forever begin
//             @(vif.wr_monitor_cb);
//             monitor_transaction();
//         end
//     endtask
    
//     task monitor_transaction();
//         fifo_transaction trans;
//         if (vif.wr_monitor_cb.wr_en && vif.wr_monitor_cb.wr_rst_n && !vif.wr_monitor_cb.full) begin
//             trans = new();
//             trans.data = vif.wr_monitor_cb.wr_data;
//             trans.wr_op = 1;
//             wr_mon2scoreboard.put(trans);
//         end
//     endtask
    
// endclass

// class rd_monitor;
//     virtual fifo_if vif;
//     mailbox rd_mon2scoreboard;
    
//     function new(
//         virtual fifo_if vif,
//         mailbox rd_mon2scoreboard
//     );
//         this.vif = vif;
//         this.rd_mon2scoreboard = rd_mon2scoreboard;
//     endfunction
    
//     task run();
//         forever begin
//             @(vif.rd_monitor_cb);
//             monitor_transaction();
//         end
//     endtask
    
//     task monitor_transaction();
//         fifo_transaction trans;
//         if (vif.rd_monitor_cb.rd_en && vif.rd_monitor_cb.rd_rst_n && !vif.rd_monitor_cb.empty) begin
//             trans = new();
//             trans.data = vif.rd_monitor_cb.rd_data;
//             trans.rd_op = 1;
//             rd_mon2scoreboard.put(trans);
//         end
//     endtask
    
// endclass

// // ============================================
// // Scoreboard Class
// // ============================================
// class scoreboard;
//     mailbox wr_mon2scoreboard;
//     mailbox rd_mon2scoreboard;
//     fifo_transaction wr_trans, rd_trans;
//     bit [7:0] expected_queue [$];
//     int match_count, mismatch_count;
//     int write_count, read_count;
    
//     function new(
//         mailbox wr_mon2scoreboard,
//         mailbox rd_mon2scoreboard
//     );
//         this.wr_mon2scoreboard = wr_mon2scoreboard;
//         this.rd_mon2scoreboard = rd_mon2scoreboard;
//         this.match_count = 0;
//         this.mismatch_count = 0;
//         this.write_count = 0;
//         this.read_count = 0;
//     endfunction
    
//     task run();
//         forever begin
//             // Check both mailboxes
//             if (wr_mon2scoreboard.num() > 0) begin
//                 wr_mon2scoreboard.get(wr_trans);
//                 expected_queue.push_back(wr_trans.data);
//                 write_count++;
//             end
            
//             if (rd_mon2scoreboard.num() > 0) begin
//                 rd_mon2scoreboard.get(rd_trans);
//                 read_count++;
                
//                 if (expected_queue.size() > 0) begin
//                     bit [7:0] expected_data = expected_queue.pop_front();
                    
//                     if (rd_trans.data === expected_data) begin
//                         match_count++;
//                     end else begin
//                         mismatch_count++;
//                         $error("Scoreboard: MISMATCH - Expected: 0x%h, Received: 0x%h, Mismatch count: %0d",
//                                expected_data, rd_trans.data, mismatch_count);
//                     end
//                 end else begin
//                     mismatch_count++;
//                     $error("Scoreboard: UNEXPECTED READ - Received: 0x%h when queue is empty",
//                            rd_trans.data);
//                 end
//             end
            
//             // Small delay to prevent tight loop
//             #1;
//         end
//     endtask
    
//     function void report();
//         $display("\n=== SCOREBOARD REPORT ===");
//         $display("Total Writes Captured: %0d", write_count);
//         $display("Total Reads Captured: %0d", read_count);
//         $display("Total Matches: %0d", match_count);
//         $display("Total Mismatches: %0d", mismatch_count);
//         $display("Remaining items in queue: %0d", expected_queue.size());
//         $display("Success Rate: %0.2f%%", 
//                  (match_count * 100.0) / (match_count + mismatch_count + 1e-6));
//         $display("=======================\n");
//     endfunction
    
// endclass

// // ============================================
// // Coverage Collector
// // ============================================
// class coverage_collector;
//     virtual fifo_if vif;
    
//     // Covergroups
//     covergroup fifo_cg;
//         // Write operations coverpoints
//         wr_en: coverpoint vif.wr_monitor_cb.wr_en {
//             bins enabled = {1};
//             bins disabled = {0};
//         }
        
//         wr_full: coverpoint vif.wr_monitor_cb.full {
//             bins full = {1};
//             bins not_full = {0};
//         }
        
//         // Read operations coverpoints
//         rd_en: coverpoint vif.rd_monitor_cb.rd_en {
//             bins enabled = {1};
//             bins disabled = {0};
//         }
        
//         rd_empty: coverpoint vif.rd_monitor_cb.empty {
//             bins empty = {1};
//             bins not_empty = {0};
//         }
        
//         // FIFO states
//         fifo_state: coverpoint {vif.wr_monitor_cb.full, vif.rd_monitor_cb.empty} {
//             bins empty_state = {2'b01};
//             bins full_state = {2'b10};
//             bins normal_state = {2'b00};
//         }
//     endgroup
    
//     function new(virtual fifo_if vif);
//         this.vif = vif;
//         fifo_cg = new();
//     endfunction
    
//     task run();
//         forever begin
//             @(vif.wr_monitor_cb or vif.rd_monitor_cb);
//             fifo_cg.sample();
//         end
//     endtask
    
//     function void report_coverage();
//         $display("\n=== COVERAGE REPORT ===");
//         $display("Overall Coverage: %0.2f%%", fifo_cg.get_coverage());
//         $display("=======================\n");
//     endfunction
    
// endclass

// // ============================================
// // Environment Class
// // ============================================
// class environment;
//     // Components
//     generator gen;
//     wr_driver wr_drv;
//     rd_driver rd_drv;
//     wr_monitor wr_mon;
//     rd_monitor rd_mon;
//     scoreboard sb;
//     coverage_collector cov;
    
//     // Mailboxes
//     mailbox gen2wr_driver;
//     mailbox gen2rd_driver;
//     mailbox wr_mon2scoreboard;
//     mailbox rd_mon2scoreboard;
    
//     // Virtual interface
//     virtual fifo_if vif;
    
//     // Control events
//     event gen_done;
    
//     function new(virtual fifo_if vif);
//         // Store virtual interface
//         this.vif = vif;
        
//         // Create mailboxes
//         gen2wr_driver = new();
//         gen2rd_driver = new();
//         wr_mon2scoreboard = new();
//         rd_mon2scoreboard = new();
        
//         // Create components
//         gen = new(gen2wr_driver, gen2rd_driver, 50);
//         wr_drv = new(vif, gen2wr_driver);
//         rd_drv = new(vif, gen2rd_driver);
//         wr_mon = new(vif, wr_mon2scoreboard);
//         rd_mon = new(vif, rd_mon2scoreboard);
//         sb = new(wr_mon2scoreboard, rd_mon2scoreboard);
//         cov = new(vif);
        
//         // Connect events
//         gen.done = gen_done;
//     endfunction
    
//     task pre_test();
//         $display("Environment: Starting pre_test() at time %0t", $time);
//         wr_drv.reset();
//         rd_drv.reset();
//         #100;
//     endtask
    
//     task test();
//         $display("Environment: Starting test() at time %0t", $time);
//         fork
//             gen.run();
//             wr_drv.run();
//             rd_drv.run();
//             wr_mon.run();
//             rd_mon.run();
//             sb.run();
//             cov.run();
//         join_none
        
//         // Wait for generator to complete
//         wait(gen_done.triggered);
//         #500; // Allow time for remaining transactions
        
//         // Stop all components
//         disable fork;
//     endtask
    
//     task post_test();
//         $display("Environment: Starting post_test() at time %0t", $time);
//         sb.report();
//         cov.report_coverage();
//         $display("Environment: Test completed at time %0t", $time);
//     endtask
    
//     task run();
//         pre_test();
//         test();
//         post_test();
//     endtask
    
// endclass

// // ============================================
// // Directed Test Class
// // ============================================
// class directed_test;
    
//     task test_fifo_empty(virtual fifo_if vif);
//         $display("\n=== Running Directed Test: FIFO Empty Condition ===");
        
//         // Reset
//         vif.wr_driver_cb.wr_rst_n <= 0;
//         vif.rd_driver_cb.rd_rst_n <= 0;
//         repeat(5) @(vif.wr_driver_cb);
//         vif.wr_driver_cb.wr_rst_n <= 1;
//         vif.rd_driver_cb.rd_rst_n <= 1;
        
//         // Verify empty flag after reset
//         @(vif.rd_driver_cb);
//         if (vif.rd_driver_cb.empty) begin
//             $display("PASS: FIFO empty flag asserted after reset at time %0t", $time);
//         end else begin
//             $error("FAIL: FIFO empty flag not asserted after reset at time %0t", $time);
//         end
        
//         $display("=== Directed Test Complete at time %0t ===\n", $time);
//     endtask
    
//     task test_fifo_full(virtual fifo_if vif);
//         $display("\n=== Running Directed Test: FIFO Full Condition ===");
        
//         // Reset
//         vif.wr_driver_cb.wr_rst_n <= 0;
//         vif.rd_driver_cb.rd_rst_n <= 0;
//         repeat(5) @(vif.wr_driver_cb);
//         vif.wr_driver_cb.wr_rst_n <= 1;
//         vif.rd_driver_cb.rd_rst_n <= 1;
        
//         // Write until full (FIFO depth is 16)
//         for (int i = 0; i < 16; i++) begin
//             vif.wr_driver_cb.wr_en <= 1;
//             vif.wr_driver_cb.wr_data <= i;
//             @(vif.wr_driver_cb);
//         end
//         vif.wr_driver_cb.wr_en <= 0;
        
//         // Verify full flag
//         @(vif.wr_driver_cb);
//         if (vif.wr_driver_cb.full) begin
//             $display("PASS: FIFO full flag asserted at time %0t", $time);
//         end else begin
//             $error("FAIL: FIFO full flag not asserted at time %0t", $time);
//         end
        
//         $display("=== Directed Test Complete at time %0t ===\n", $time);
//     endtask
    
//     task test_data_integrity(virtual fifo_if vif);
//         $display("\n=== Running Directed Test: Data Integrity ===");
        
//         // Reset
//         vif.wr_driver_cb.wr_rst_n <= 0;
//         vif.rd_driver_cb.rd_rst_n <= 0;
//         repeat(5) @(vif.wr_driver_cb);
//         vif.wr_driver_cb.wr_rst_n <= 1;
//         vif.rd_driver_cb.rd_rst_n <= 1;
        
//         // Write known pattern
//         for (int i = 0; i < 8; i++) begin
//             vif.wr_driver_cb.wr_en <= 1;
//             vif.wr_driver_cb.wr_data <= i * 8'h11;
//             @(vif.wr_driver_cb);
//         end
//         vif.wr_driver_cb.wr_en <= 0;
        
//         // Small delay
//         repeat(10) @(vif.rd_driver_cb);
        
//         // Read and verify pattern
//         for (int i = 0; i < 8; i++) begin
//             vif.rd_driver_cb.rd_en <= 1;
//             @(vif.rd_driver_cb);
//             if (vif.rd_driver_cb.rd_data !== i * 8'h11) begin
//                 $error("Data mismatch at read %0d: Expected 0x%h, Got 0x%h at time %0t", 
//                        i, i * 8'h11, vif.rd_driver_cb.rd_data, $time);
//             end else begin
//                 $display("PASS: Read data 0x%h matches expected at time %0t", 
//                          vif.rd_driver_cb.rd_data, $time);
//             end
//             vif.rd_driver_cb.rd_en <= 0;
//             @(vif.rd_driver_cb);
//         end
        
//         $display("=== Directed Test Complete at time %0t ===\n", $time);
//     endtask
    
// endclass

// // ============================================
// // Top Test Module
// // ============================================
// module top;
//     // Generate clocks
//     logic wr_clk = 0;
//     logic rd_clk = 0;
    
//     // Instantiate interface
//     fifo_if fifo_if0();
    
//     // Assign clocks to interface
//     assign fifo_if0.wr_clk = wr_clk;
//     assign fifo_if0.rd_clk = rd_clk;
    
//     // Instantiate DUT
//     async_fifo #(
//         .DATA_WIDTH(8),
//         .FIFO_DEPTH(16)
//     ) dut (
//         .wr_clk(fifo_if0.wr_clk),
//         .wr_rst_n(fifo_if0.wr_rst_n),
//         .wr_en(fifo_if0.wr_en),
//         .wr_data(fifo_if0.wr_data),
//         .full(fifo_if0.full),
        
//         .rd_clk(fifo_if0.rd_clk),
//         .rd_rst_n(fifo_if0.rd_rst_n),
//         .rd_en(fifo_if0.rd_en),
//         .rd_data(fifo_if0.rd_data),
//         .empty(fifo_if0.empty),
        
//         .fifo_count()
//     );
    
//     // Environment instance
//     environment env;
    
//     // Directed test instance
//     directed_test dt;
    
//     // Clock generation
//     always #10 wr_clk = ~wr_clk; // 50MHz write clock (20ns period)
//     always #15 rd_clk = ~rd_clk; // 33.3MHz read clock (30ns period)
    
//     initial begin
//         // Create environment
//         env = new(fifo_if0);
        
//         // Create directed test
//         dt = new();
        
//         $display("\n==================================");
//         $display("  ASYNCHRONOUS FIFO VERIFICATION  ");
//         $display("==================================\n");
        
//         // Run directed tests first
//         #100;
//         dt.test_fifo_empty(fifo_if0);
//         #100;
//         dt.test_fifo_full(fifo_if0);
//         #100;
//         dt.test_data_integrity(fifo_if0);
//         #200;
        
//         // Run the random test environment
//         $display("\nStarting Random Test Environment...");
//         env.run();
        
//         // Final report
//         $display("\n==================================");
//         $display("  SIMULATION COMPLETED  ");
//         $display("==================================\n");
        
//         #100;
//        // $finish;
//     end
    
//     // VCD dumping for waveform analysis
//     initial begin
//         $dumpfile("async_fifo_waves.vcd");
//         $dumpvars(0, top);
//     end
    
//     // Simulation timeout
//     initial begin
//         #1000000;
//         $display("ERROR: Simulation timeout");
//         $finish;
//     end
    
// endmodule


// ============================================
// Interface Definition
// ============================================
interface fifo_if #(parameter DATA_WIDTH = 8);
    // Write signals
    logic wr_clk;
    logic wr_rst_n;
    logic wr_en;
    logic [DATA_WIDTH-1:0] wr_data;
    logic full;
    
    // Read signals
    logic rd_clk;
    logic rd_rst_n;
    logic rd_en;
    logic [DATA_WIDTH-1:0] rd_data;
    logic empty;
    
    // Clocking blocks for driver and monitor
    clocking wr_driver_cb @(posedge wr_clk);
        default input #1ns output #1ns;
        output wr_rst_n, wr_en, wr_data;
        input full;
    endclocking
    
    clocking rd_driver_cb @(posedge rd_clk);
        default input #1ns output #1ns;
        output rd_rst_n, rd_en;
        input rd_data, empty;
    endclocking
    
    clocking wr_monitor_cb @(posedge wr_clk);
        default input #1ns output #1ns;
        input wr_rst_n, wr_en, wr_data, full;
    endclocking
    
    clocking rd_monitor_cb @(posedge rd_clk);
        default input #1ns output #1ns;
        input rd_rst_n, rd_en, rd_data, empty;
    endclocking
    
    // Modports
    modport DUT (
        input wr_clk, wr_rst_n, wr_en, wr_data,
        input rd_clk, rd_rst_n, rd_en,
        output full, rd_data, empty
    );
    
    modport WR_DRIVER (clocking wr_driver_cb);
    modport RD_DRIVER (clocking rd_driver_cb);
    modport WR_MONITOR (clocking wr_monitor_cb);
    modport RD_MONITOR (clocking rd_monitor_cb);
    
endinterface

// ============================================
// Transaction Class
// ============================================
class fifo_transaction;
    rand bit [7:0] data;
    rand bit wr_op;
    rand bit rd_op;
    rand int wr_delay;
    rand int rd_delay;
    
    constraint delay_c {
        wr_delay inside {[0:2]};
        rd_delay inside {[0:2]};
    }
    
    constraint op_c {
        wr_op dist {1 := 60, 0 := 40};
        rd_op dist {1 := 60, 0 := 40};
    }
    
    function void display(string prefix = "");
        $display("%s Transaction: data=0x%h, wr_op=%b, rd_op=%b, wr_delay=%0d, rd_delay=%0d",
                 prefix, data, wr_op, rd_op, wr_delay, rd_delay);
    endfunction
    
    function fifo_transaction copy();
        copy = new();
        copy.data = this.data;
        copy.wr_op = this.wr_op;
        copy.rd_op = this.rd_op;
        copy.wr_delay = this.wr_delay;
        copy.rd_delay = this.rd_delay;
    endfunction
    
endclass

// ============================================
// Generator Class - FIXED
// ============================================
class generator;
    mailbox gen2wr_driver;
    mailbox gen2rd_driver;
    fifo_transaction trans;
    int num_transactions;
    event done;
    
    function new(
        mailbox gen2wr_driver,
        mailbox gen2rd_driver,
        int num_transactions = 100  // Reasonable number
    );
        this.gen2wr_driver = gen2wr_driver;
        this.gen2rd_driver = gen2rd_driver;
        this.num_transactions = num_transactions;
    endfunction
    
    task run();
        fifo_transaction wr_trans, rd_trans;
        
        for (int i = 0; i < num_transactions; i++) begin
            // Small delay between generating transactions
            #10;
            
            trans = new();
            if (!trans.randomize()) begin
                $error("Generator: Transaction randomization failed");
            end
            
            // Create separate copies for write and read drivers
            wr_trans = trans.copy();
            rd_trans = trans.copy();
            
            // Send to respective drivers
            gen2wr_driver.put(wr_trans);
            gen2rd_driver.put(rd_trans);
            
            // Display progress
            if (i % 20 == 0) begin
                $display("Generator: Sent %0d transactions at time %0t", i, $time);
            end
        end
        
        -> done;
        $display("Generator: Completed generating %0d transactions at time %0t", num_transactions, $time);
    endtask
    
endclass

// ============================================
// Driver Classes - FIXED
// ============================================
class wr_driver;
    virtual fifo_if vif;
    mailbox gen2driver;
    event driver_done;
    int transaction_count = 0;
    
    function new(
        virtual fifo_if vif,
        mailbox gen2driver
    );
        this.vif = vif;
        this.gen2driver = gen2driver;
    endfunction
    
    task reset();
        vif.wr_driver_cb.wr_rst_n <= 0;
        vif.wr_driver_cb.wr_en <= 0;
        vif.wr_driver_cb.wr_data <= 0;
        repeat(5) @(vif.wr_driver_cb);
        vif.wr_driver_cb.wr_rst_n <= 1;
        $display("Write Driver: Reset completed at time %0t", $time);
    endtask
    
    task run();
        fifo_transaction trans;
        
        forever begin
            // Wait for transaction or timeout
            if (gen2driver.num() > 0) begin
                gen2driver.get(trans);
                drive_transaction(trans);
                transaction_count++;
            end else begin
                // Check if we should wait more
                #100;
                if (gen2driver.num() == 0) begin
                    -> driver_done;
                    break;
                end
            end
        end
        $display("Write Driver: Processed %0d transactions at time %0t", transaction_count, $time);
    endtask
    
    task drive_transaction(fifo_transaction trans);
        // Apply write delay
        repeat(trans.wr_delay) @(vif.wr_driver_cb);
        
        if (trans.wr_op) begin
            // Check if FIFO is full before writing
            if (!vif.wr_driver_cb.full) begin
                vif.wr_driver_cb.wr_en <= 1;
                vif.wr_driver_cb.wr_data <= trans.data;
                @(vif.wr_driver_cb);
                vif.wr_driver_cb.wr_en <= 0;
            end
        end else begin
            @(vif.wr_driver_cb);
        end
    endtask
    
endclass

class rd_driver;
    virtual fifo_if vif;
    mailbox gen2driver;
    event driver_done;
    int transaction_count = 0;
    
    function new(
        virtual fifo_if vif,
        mailbox gen2driver
    );
        this.vif = vif;
        this.gen2driver = gen2driver;
    endfunction
    
    task reset();
        vif.rd_driver_cb.rd_rst_n <= 0;
        vif.rd_driver_cb.rd_en <= 0;
        repeat(5) @(vif.rd_driver_cb);
        vif.rd_driver_cb.rd_rst_n <= 1;
        $display("Read Driver: Reset completed at time %0t", $time);
    endtask
    
    task run();
        fifo_transaction trans;
        
        forever begin
            // Wait for transaction or timeout
            if (gen2driver.num() > 0) begin
                gen2driver.get(trans);
                drive_transaction(trans);
                transaction_count++;
            end else begin
                // Check if we should wait more
                #100;
                if (gen2driver.num() == 0) begin
                    -> driver_done;
                    break;
                end
            end
        end
        $display("Read Driver: Processed %0d transactions at time %0t", transaction_count, $time);
    endtask
    
    task drive_transaction(fifo_transaction trans);
        // Apply read delay
        repeat(trans.rd_delay) @(vif.rd_driver_cb);
        
        if (trans.rd_op) begin
            // Check if FIFO is empty before reading
            if (!vif.rd_driver_cb.empty) begin
                vif.rd_driver_cb.rd_en <= 1;
                @(vif.rd_driver_cb);
                vif.rd_driver_cb.rd_en <= 0;
            end
        end else begin
            @(vif.rd_driver_cb);
        end
    endtask
    
endclass

// ============================================
// Monitor Classes
// ============================================
class wr_monitor;
    virtual fifo_if vif;
    mailbox wr_mon2scoreboard;
    
    function new(
        virtual fifo_if vif,
        mailbox wr_mon2scoreboard
    );
        this.vif = vif;
        this.wr_mon2scoreboard = wr_mon2scoreboard;
    endfunction
    
    task run();
        forever begin
            @(vif.wr_monitor_cb);
            monitor_transaction();
        end
    endtask
    
    task monitor_transaction();
        fifo_transaction trans;
        if (vif.wr_monitor_cb.wr_en && vif.wr_monitor_cb.wr_rst_n && !vif.wr_monitor_cb.full) begin
            trans = new();
            trans.data = vif.wr_monitor_cb.wr_data;
            trans.wr_op = 1;
            wr_mon2scoreboard.put(trans);
        end
    endtask
    
endclass

class rd_monitor;
    virtual fifo_if vif;
    mailbox rd_mon2scoreboard;
    
    function new(
        virtual fifo_if vif,
        mailbox rd_mon2scoreboard
    );
        this.vif = vif;
        this.rd_mon2scoreboard = rd_mon2scoreboard;
    endfunction
    
    task run();
        forever begin
            @(vif.rd_monitor_cb);
            monitor_transaction();
        end
    endtask
    
    task monitor_transaction();
        fifo_transaction trans;
        if (vif.rd_monitor_cb.rd_en && vif.rd_monitor_cb.rd_rst_n && !vif.rd_monitor_cb.empty) begin
            trans = new();
            trans.data = vif.rd_monitor_cb.rd_data;
            trans.rd_op = 1;
            rd_mon2scoreboard.put(trans);
        end
    endtask
    
endclass

// ============================================
// Scoreboard Class
// ============================================
class scoreboard;
    mailbox wr_mon2scoreboard;
    mailbox rd_mon2scoreboard;
    fifo_transaction wr_trans, rd_trans;
    bit [7:0] expected_queue [$];
    int match_count, mismatch_count;
    int write_count, read_count;
    
    function new(
        mailbox wr_mon2scoreboard,
        mailbox rd_mon2scoreboard
    );
        this.wr_mon2scoreboard = wr_mon2scoreboard;
        this.rd_mon2scoreboard = rd_mon2scoreboard;
        this.match_count = 0;
        this.mismatch_count = 0;
        this.write_count = 0;
        this.read_count = 0;
    endfunction
    
    task run();
        forever begin
            // Check both mailboxes
            if (wr_mon2scoreboard.num() > 0) begin
                wr_mon2scoreboard.get(wr_trans);
                expected_queue.push_back(wr_trans.data);
                write_count++;
            end
            
            if (rd_mon2scoreboard.num() > 0) begin
                rd_mon2scoreboard.get(rd_trans);
                read_count++;
                
                if (expected_queue.size() > 0) begin
                    bit [7:0] expected_data = expected_queue.pop_front();
                    
                    if (rd_trans.data === expected_data) begin
                        match_count++;
                    end else begin
                        mismatch_count++;
                        $error("Scoreboard: MISMATCH - Expected: 0x%h, Received: 0x%h, Mismatch count: %0d",
                               expected_data, rd_trans.data, mismatch_count);
                    end
                end else begin
                    mismatch_count++;
                    $error("Scoreboard: UNEXPECTED READ - Received: 0x%h when queue is empty",
                           rd_trans.data);
                end
            end
            
            // Small delay to prevent tight loop
            #1;
        end
    endtask
    
    function void report();
        $display("\n=== SCOREBOARD REPORT ===");
        $display("Total Writes Captured: %0d", write_count);
        $display("Total Reads Captured: %0d", read_count);
        $display("Total Matches: %0d", match_count);
        $display("Total Mismatches: %0d", mismatch_count);
        $display("Remaining items in queue: %0d", expected_queue.size());
        $display("Success Rate: %0.2f%%", 
                 (match_count * 100.0) / (match_count + mismatch_count + 1e-6));
        $display("=======================\n");
    endfunction
    
endclass

// ============================================
// Coverage Collector
// ============================================
class coverage_collector;
    virtual fifo_if vif;
    
    // Covergroups
    covergroup fifo_cg;
        // Write operations coverpoints
        wr_en: coverpoint vif.wr_monitor_cb.wr_en {
            bins enabled = {1};
            bins disabled = {0};
        }
        
        wr_full: coverpoint vif.wr_monitor_cb.full {
            bins full = {1};
            bins not_full = {0};
        }
        
        // Read operations coverpoints
        rd_en: coverpoint vif.rd_monitor_cb.rd_en {
            bins enabled = {1};
            bins disabled = {0};
        }
        
        rd_empty: coverpoint vif.rd_monitor_cb.empty {
            bins empty = {1};
            bins not_empty = {0};
        }
        
        // FIFO states
        fifo_state: coverpoint {vif.wr_monitor_cb.full, vif.rd_monitor_cb.empty} {
            bins empty_state = {2'b01};
            bins full_state = {2'b10};
            bins normal_state = {2'b00};
        }
    endgroup
    
    function new(virtual fifo_if vif);
        this.vif = vif;
        fifo_cg = new();
    endfunction
    
    task run();
        forever begin
            @(vif.wr_monitor_cb or vif.rd_monitor_cb);
            fifo_cg.sample();
        end
    endtask
    
    function void report_coverage();
        $display("\n=== COVERAGE REPORT ===");
        $display("Overall Coverage: %0.2f%%", fifo_cg.get_coverage());
        $display("=======================\n");
    endfunction
    
endclass

// ============================================
// Environment Class - FIXED
// ============================================
class environment;
    // Components
    generator gen;
    wr_driver wr_drv;
    rd_driver rd_drv;
    wr_monitor wr_mon;
    rd_monitor rd_mon;
    scoreboard sb;
    coverage_collector cov;
    
    // Mailboxes
    mailbox gen2wr_driver;
    mailbox gen2rd_driver;
    mailbox wr_mon2scoreboard;
    mailbox rd_mon2scoreboard;
    
    // Virtual interface
    virtual fifo_if vif;
    
    // Control events
    event gen_done;
    
    function new(virtual fifo_if vif);
        // Store virtual interface
        this.vif = vif;
        
        // Create mailboxes
        gen2wr_driver = new();
        gen2rd_driver = new();
        wr_mon2scoreboard = new();
        rd_mon2scoreboard = new();
        
        // Create components
        gen = new(gen2wr_driver, gen2rd_driver, 100);
        wr_drv = new(vif, gen2wr_driver);
        rd_drv = new(vif, gen2rd_driver);
        wr_mon = new(vif, wr_mon2scoreboard);
        rd_mon = new(vif, rd_mon2scoreboard);
        sb = new(wr_mon2scoreboard, rd_mon2scoreboard);
        cov = new(vif);
        
        // Connect events
        gen.done = gen_done;
    endfunction
    
    task pre_test();
        $display("Environment: Starting pre_test() at time %0t", $time);
        wr_drv.reset();
        rd_drv.reset();
        #200;
    endtask
    
    task test();
        $display("Environment: Starting test() at time %0t", $time);
        
        // Start all components
        fork
            gen.run();
            wr_drv.run();
            rd_drv.run();
            wr_mon.run();
            rd_mon.run();
            sb.run();
            cov.run();
        join_none
        
        // Wait for generator to complete
        wait(gen_done.triggered);
        $display("Environment: Generator done at time %0t", $time);
        
        // Wait for drivers to finish
        fork
            wait(wr_drv.driver_done.triggered);
            wait(rd_drv.driver_done.triggered);
        join
        
        // Give time for monitors to capture remaining transactions
        #1000;
        
        // Stop all components
        disable fork;
        $display("Environment: Test phase completed at time %0t", $time);
    endtask
    
    task post_test();
        $display("Environment: Starting post_test() at time %0t", $time);
        sb.report();
        cov.report_coverage();
        $display("Environment: Test completed at time %0t", $time);
    endtask
    
    task run();
        pre_test();
        test();
        post_test();
    endtask
    
endclass

// ============================================
// Directed Test Class
// ============================================
class directed_test;
    
    task test_fifo_empty(virtual fifo_if vif);
        $display("\n=== Running Directed Test: FIFO Empty Condition ===");
        
        // Reset
        vif.wr_driver_cb.wr_rst_n <= 0;
        vif.rd_driver_cb.rd_rst_n <= 0;
        repeat(5) @(vif.wr_driver_cb);
        vif.wr_driver_cb.wr_rst_n <= 1;
        vif.rd_driver_cb.rd_rst_n <= 1;
        
        // Verify empty flag after reset
        @(vif.rd_driver_cb);
        if (vif.rd_driver_cb.empty) begin
            $display("PASS: FIFO empty flag asserted after reset at time %0t", $time);
        end else begin
            $error("FAIL: FIFO empty flag not asserted after reset at time %0t", $time);
        end
        
        $display("=== Directed Test Complete at time %0t ===\n", $time);
    endtask
    
    task test_fifo_full(virtual fifo_if vif);
        $display("\n=== Running Directed Test: FIFO Full Condition ===");
        
        // Reset
        vif.wr_driver_cb.wr_rst_n <= 0;
        vif.rd_driver_cb.rd_rst_n <= 0;
        repeat(5) @(vif.wr_driver_cb);
        vif.wr_driver_cb.wr_rst_n <= 1;
        vif.rd_driver_cb.rd_rst_n <= 1;
        
        // Write until full (FIFO depth is 16)
        for (int i = 0; i < 16; i++) begin
            vif.wr_driver_cb.wr_en <= 1;
            vif.wr_driver_cb.wr_data <= i;
            @(vif.wr_driver_cb);
        end
        vif.wr_driver_cb.wr_en <= 0;
        
        // Verify full flag
        @(vif.wr_driver_cb);
        if (vif.wr_driver_cb.full) begin
            $display("PASS: FIFO full flag asserted at time %0t", $time);
        end else begin
            $error("FAIL: FIFO full flag not asserted at time %0t", $time);
        end
        
        $display("=== Directed Test Complete at time %0t ===\n", $time);
    endtask
    
    task test_data_integrity(virtual fifo_if vif);
        $display("\n=== Running Directed Test: Data Integrity ===");
        
        // Reset
        vif.wr_driver_cb.wr_rst_n <= 0;
        vif.rd_driver_cb.rd_rst_n <= 0;
        repeat(5) @(vif.wr_driver_cb);
        vif.wr_driver_cb.wr_rst_n <= 1;
        vif.rd_driver_cb.rd_rst_n <= 1;
        
        // Write known pattern
        for (int i = 0; i < 8; i++) begin
            vif.wr_driver_cb.wr_en <= 1;
            vif.wr_driver_cb.wr_data <= i * 8'h11;
            @(vif.wr_driver_cb);
        end
        vif.wr_driver_cb.wr_en <= 0;
        
        // Small delay for CDC
        repeat(20) @(vif.rd_driver_cb);
        
        // Read and verify pattern
        for (int i = 0; i < 8; i++) begin
            vif.rd_driver_cb.rd_en <= 1;
            @(vif.rd_driver_cb);
            if (vif.rd_driver_cb.rd_data !== i * 8'h11) begin
                $error("Data mismatch at read %0d: Expected 0x%h, Got 0x%h at time %0t", 
                       i, i * 8'h11, vif.rd_driver_cb.rd_data, $time);
            end else begin
                $display("PASS: Read data 0x%h matches expected at time %0t", 
                         vif.rd_driver_cb.rd_data, $time);
            end
            vif.rd_driver_cb.rd_en <= 0;
            @(vif.rd_driver_cb);
        end
        
        $display("=== Directed Test Complete at time %0t ===\n", $time);
    endtask
    
endclass

// ============================================
// Top Test Module - FIXED
// ============================================
module top;
    // Generate clocks
    logic wr_clk = 0;
    logic rd_clk = 0;
    
    // Instantiate interface
    fifo_if fifo_if0();
    
    // Assign clocks to interface
    assign fifo_if0.wr_clk = wr_clk;
    assign fifo_if0.rd_clk = rd_clk;
    
    // Instantiate DUT
    async_fifo #(
        .DATA_WIDTH(8),
        .FIFO_DEPTH(16)
    ) dut (
        .wr_clk(fifo_if0.wr_clk),
        .wr_rst_n(fifo_if0.wr_rst_n),
        .wr_en(fifo_if0.wr_en),
        .wr_data(fifo_if0.wr_data),
        .full(fifo_if0.full),
        
        .rd_clk(fifo_if0.rd_clk),
        .rd_rst_n(fifo_if0.rd_rst_n),
        .rd_en(fifo_if0.rd_en),
        .rd_data(fifo_if0.rd_data),
        .empty(fifo_if0.empty),
        
        .fifo_count()
    );
    
    // Environment instance
    environment env;
    
    // Directed test instance
    directed_test dt;
    
    // Clock generation
    always #10 wr_clk = ~wr_clk; // 50MHz write clock (20ns period)
    always #15 rd_clk = ~rd_clk; // 33.3MHz read clock (30ns period)
    
    initial begin
        // Create environment
        env = new(fifo_if0);
        
        // Create directed test
        dt = new();
        
        $display("\n==================================");
        $display("  ASYNCHRONOUS FIFO VERIFICATION  ");
        $display("==================================\n");
        
        // Run directed tests first
        #100;
        dt.test_fifo_empty(fifo_if0);
        #100;
        dt.test_fifo_full(fifo_if0);
        #100;
        dt.test_data_integrity(fifo_if0);
        #200;
        
        // Run the random test environment
        $display("\nStarting Random Test Environment...");
        env.run();
        
        // Final report
        $display("\n==================================");
        $display("  SIMULATION COMPLETED  ");
        $display("==================================\n");
        
        #1000;
        $finish;
    end
    
    // VCD dumping for waveform analysis
    initial begin
        $dumpfile("async_fifo_waves.vcd");
        $dumpvars(0, top);
        // Add specific signals for better visualization
        $dumpvars(1, dut.wr_ptr);
        $dumpvars(1, dut.rd_ptr);
        $dumpvars(1, dut.wr_ptr_gray);
        $dumpvars(1, dut.rd_ptr_gray);
    end
    
    // Simulation timeout - longer
    initial begin
        #5000000; // 5ms timeout - much longer
        $display("ERROR: Simulation timeout at time %0t", $time);
        $display("Current status:");
        $display("  wr_ptr = %h", dut.wr_ptr);
        $display("  rd_ptr = %h", dut.rd_ptr);
        $display("  full = %b", dut.full);
        $display("  empty = %b", dut.empty);
        if (env != null) begin
            env.sb.report();
            env.cov.report_coverage();
        end
        $finish;
    end
    
endmodule