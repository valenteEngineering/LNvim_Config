return {
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			"rcarriga/nvim-dap-ui",
			"theHamsta/nvim-dap-virtual-text",
			"nvim-neotest/nvim-nio",
			"mfussenegger/nvim-dap-python",
		},
		config = function()
			local dap = require("dap")
			local dapui = require("dapui")
			local dap_python = require("dap-python")

			-- 1. INITIAL SETUP
			dapui.setup()
			require("nvim-dap-virtual-text").setup({
				commented = true,
			})

			-- 2. PYTHON ADAPTER SETUP
			local debugpy_path = vim.fn.stdpath("data") .. "/mason/packages/debugpy/venv/bin/python"
			dap_python.setup(debugpy_path)

			-- 🔑 NEW: ADD ATTACH CONFIGURATION HERE
			-- This tells DAP how to talk to your Molten Kernel
			dap.configurations.python = {
				{
					type = "python",
					request = "launch",
					name = "Launch file",
					program = "${file}",
					pythonPath = function()
						return "python3"
					end,
				},
				{
					type = "python",
					request = "attach",
					name = "Attach to Jupyter (Molten)",
					connect = {
						host = "127.0.0.1",
						port = 5678,
					},
					mode = "remote",

					-- IF THIS FAILS YOU NEED THE BELLOW CODE AS A CELL AT THE TOP
					-- # %% User Debug testing
					-- import debugpy
					-- # Use an integer, not a string in parentheses
					-- debugpy.listen(5678)
				},
			}

			-- 3. UI AUTO-OPEN/CLOSE
			dap.listeners.after.event_initialized["dapui_config"] = function()
				dapui.open()
			end
			dap.listeners.before.event_terminated["dapui_config"] = function()
				dapui.close()
			end
			dap.listeners.before.event_exited["dapui_config"] = function()
				dapui.close()
			end

			-- 4. KEYBINDINGS
			vim.keymap.set("n", "<leader>db", dap.toggle_breakpoint, { desc = "Debug: Toggle Breakpoint" })
			vim.keymap.set("n", "<leader>dB", function()
				dap.set_breakpoint(vim.fn.input("Breakpoint condition: "))
			end, { desc = "Debug: Set Conditional Breakpoint" })

			-- 🔑 UPDATED SMART CONTINUE
			-- We changed this to just 'dap.continue()' so it shows you the menu
			-- (Launch vs Attach) when you first start.
			vim.keymap.set("n", "<leader>dc", function()
				dap.continue()
			end, { desc = "Debug: Start/Continue (Select Launch or Attach)" })

			-- Stepping
			vim.keymap.set("n", "<leader>do", dap.step_over, { desc = "Debug: Step Over" })
			vim.keymap.set("n", "<leader>di", dap.step_into, { desc = "Debug: Step Into" })
			vim.keymap.set("n", "<leader>dt", dap.step_out, { desc = "Debug: Step Out" })

			-- UI & Management
			vim.keymap.set("n", "<leader>du", dapui.toggle, { desc = "Debug: Toggle UI Windows" })
			vim.keymap.set("n", "<leader>dr", dap.repl.open, { desc = "Debug: Open REPL" })
			vim.keymap.set("n", "<leader>dq", dap.terminate, { desc = "Debug: Terminate Session" })

			-- Variable Hover
			vim.keymap.set("n", "<leader>dh", function()
				require("dap.ui.widgets").hover()
			end, { desc = "Debug: Hover Variable" })
		end,
	},
}
