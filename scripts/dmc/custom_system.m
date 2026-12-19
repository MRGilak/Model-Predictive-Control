run(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'initDemo.m'));
clear; close all; clc;

%% Choose the system
params = struct();
params.plant = systems.three_tanks();
params.x0 = params.plant.x_op;
params.u0_nonlinear = params.plant.u_op;

%% Reference signal
params.Ts = 2;
params.tf = 600;
params.N = params.tf / params.Ts;
params.Ref = repelem([1; 1.3; 0.8; 1], params.N / 4);

%% Define parameters
params.P = 20;
params.M = 5;
params.alpha = 0.7;
params.Q = ones(params.P, 1);
params.R = 1 * ones(params.M, 1);
params.N_model = 80;
params.disturbance_amp = 0.05;
params.disturbance_start_time = 520;
params.noise_power = -80;
params.is_programmed = false;
params.is_open_loop = false;

%% Run simulations
results_lin = simulate_linear_system(params);
results_nonlin = simulate_nonlinear_system(params);

%% Plot results
plot_simulation_results(results_lin, results_nonlin, params, true);
