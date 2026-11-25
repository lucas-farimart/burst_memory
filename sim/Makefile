#=======================================================
#  VARIAVEIS
#=======================================================
TIME_SCALE = -timescale 1ns/10ps
FLAGS = -64bit -sv -access +rwc $(TIME_SCALE)

#=======================================================
#  COMANDOS
#=======================================================
.PHONY: all elaborate burst burst-gui burst-mult debug clean

all: clean burst

elaborate:
	clear
	xrun -elaborate $(FLAGS) $(BURST_FILES)

burst:
	clear
	xrun $(FLAGS) -f run_burst.f

burst-gui:
	clear
	xrun $(FLAGS) -f run_burst.f -gui

phased-gui:
	clear
	xrun $(FLAGS) -f run_phased.f -gui

burst-mult:
	clear
	xrun $(FLAGS) -f run_mult.f -gui

clean:
	@rm -rf waveforms/waves.shm ./xcelium.d ./erros.log ./xrun.key ./xrun.history
	@echo "Tudo limpo chefia"

debug:
	@grep "*E," xrun.log > erros.log
	@code erros.log