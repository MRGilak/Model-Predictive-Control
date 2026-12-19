function [results, sr] = simulate_nonlinear_system(params)
    if isfield(params, 'plant')
        plant = params.plant;
    else
        plant = systems.cart_spring_dmc();
    end
    if isfield(params, 'model_step_fn')
        plant.f_model = params.model_step_fn;
        plant.jacobian = [];      % both belonged to the replaced model
        plant.linear_model = [];
    end
    if isfield(params, 'actual_step_fn')
        plant.f_actual = params.actual_step_fn;
    end

    N = params.N;
    Ts = params.Ts;

    sys_d = get_linear_model(plant, Ts);

    N_model = params.N_model;
    Ref = padarray(params.Ref(:), max(0, N - numel(params.Ref)), 'replicate', 'post');

    [sr_all, ~] = step(sys_d, (0:N_model)*Ts);
    sr = sr_all(2:end);

    x0 = params.x0(:);
    controller_cfg = struct('sr', sr, 'p', params.P, 'm', params.M, ...
        'a', params.alpha, 'Q', params.Q, 'R', params.R, ...
        'u0', params.u0_nonlinear, 'y0', plant.h(x0), ...
        'is_programmed', params.is_programmed, ...
        'is_open_loop', params.is_open_loop, ...
        'mode', 'nonlinear', 'Ts', Ts, ...
        'plant', plant);
    controller = controllers.dmc.DMCController(controller_cfg);

    Y = zeros(N, 1);
    Y(1) = plant.h(x0);

    results = struct('Y', Y, 'U', zeros(N,1), 'X', zeros(N,numel(x0)), ...
                     'DU', zeros(N,1), 'Ref_filtered', zeros(N,1), ...
                     'time', (0:N-1)'*Ts, 'd', zeros(N, 1), 'y_prev', zeros(N, 1));

    x_actual = x0(:);
    x_model = x0(:);
    y_measured = plant.h(x0);
    disturbance_start_step = round(params.disturbance_start_time / Ts);

    for k = 1:N
        ref_window = Ref(k:min(N,k+params.P-1));
        [u_next, info] = controller.step(y_measured, ref_window, x_model);

        % Store control inputs
        results.U(k) = u_next;
        results.DU(k) = info.du;

        % Disturbances and noise
        w1 = params.disturbance_amp * (k >= disturbance_start_step & k <= (disturbance_start_step + 1));
        w2 = wgn(1, 1, params.noise_power);

        % Apply full absolute input
        u_actual = results.U(k);

        % Propagate model and actual systems separately
        x_model = plant.f_model(x_model, u_actual, Ts);
        x_actual = plant.f_actual(x_actual, u_actual, Ts, w1);

        y = plant.h(x_actual) + w2;
        results.Y(k) = y;
        results.X(k,:) = x_actual';
        y_measured = y;

        % Reference filtering
        if k == 1
            results.Ref_filtered(k) = Ref(k);
        else
            results.Ref_filtered(k) = params.alpha * results.Ref_filtered(k - 1) + (1 - params.alpha) * Ref(k);
        end

        results.d(k) = info.d;
        results.y_prev(k) = controller.y_prev;
    end
end