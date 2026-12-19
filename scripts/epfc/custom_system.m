run(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'initDemo.m'));
clear; close all; clc;

%% Choose the system
plant = systems.three_tanks();
x0 = plant.x_op;
u0 = plant.u_op;

%% Parameters
Ts = 2;
tf = 600;
N_model = 50;

mu = [8, 12, 16];
m = [0];
q = ones(1, length(mu));
r = 0.1 * ones(1, length(m));
psi = 0.3 * ones(1, length(mu));

noise_power = -80;
dist_amp = 0.05;
dist_time = 520;
dist_duration = 1;

u_min = 0;      % flow into the tank cannot be negative
u_max = inf;    % no upper limit

beta = 0.1;
Ni = 5;
TOL = 1e-3;

%% Reference signal
Ref = repelem([1; 1.3; 0.8; 1], tf / Ts / 4);

%% Run simulation
method = 'jacobian';
is_programmed_ref = false;

results = simulate_closed_loop(method, Ts, tf, N_model, mu, m, q, r, psi, ...
                         noise_power, dist_amp, dist_time, dist_duration, ...
                         u_min, u_max, x0, u0, Ref, beta, Ni, TOL, is_programmed_ref, ...
                         [], [], plant);

%% Plot results
plot_simulation_results(results.time, results.Y, Ref, ...
                        results.U, results.V, results.DU, ...
                        results.X, u_min, u_max, dist_time, dist_amp, tf);
