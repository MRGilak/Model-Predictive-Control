function results = simulate_closed_loop(linearization_method, Ts, tf, N_model, mu, m, q, r, psi, ...
                                        noise_power, dist_amp, dist_time, dist_duration, ...
                                        u_min, u_max, x0, u0, Ref, beta, Ni, TOL, is_programmed_ref, ...
                                        update_actual_fn, update_model_fn, plant)
    % plant (see systems.make_plant) defaults to the cart with a nonlinear spring.
    % update_actual_fn and update_model_fn, if given, override its dynamics.
    if nargin < 22 || isempty(is_programmed_ref)
        is_programmed_ref = false;
    end
    if nargin < 25 || isempty(plant)
        plant = systems.cart_spring_epfc();
    end
    if nargin >= 23 && ~isempty(update_actual_fn)
        plant.f_actual = update_actual_fn;
    end
    if nargin >= 24 && ~isempty(update_model_fn)
        plant.f_model = update_model_fn;
        plant.jacobian = [];  % belonged to the replaced model
    end

    N = tf / Ts;
    x0 = x0(:);

    Y = zeros(N, 1); Y(1) = plant.h(x0);
    U = zeros(N, 1);
    V = zeros(N, 1);
    DU = zeros(N, 1);
    D = zeros(N, 1);
    X = zeros(N, numel(x0));
    X(1, :) = x0';

    controller_cfg = struct(...
        'linearization_method', linearization_method, ...
        'Ts', Ts, ...
        'N_model', N_model, ...
        'mu', mu, ...
        'm', m, ...
        'q', q, ...
        'r', r, ...
        'psi', psi, ...
        'u_min', u_min, ...
        'u_max', u_max, ...
        'beta', beta, ...
        'Ni', Ni, ...
        'TOL', TOL, ...
        'is_programmed_ref', is_programmed_ref, ...
        'x0', x0, ...
        'u0', u0, ...
        'plant', plant);

    controller = controllers.epfc.EPFCController(controller_cfg);

    x_actual = x0;
    x_model = x0;
    dist_sample = dist_time / Ts;

    for k = 2:N
        current_y = Y(k - 1);
        current_ref = Ref(k);
        ref_future = Ref(k:end);

        [u, info] = controller.step(x_model, current_y, current_ref, ref_future);

        if k >= dist_sample && k < dist_sample + dist_duration
            dist = dist_amp;
        else
            dist = 0;
        end

        x_model = plant.f_model(x_model, u, Ts);
        x_actual = plant.f_actual(x_actual, u, Ts, dist);
        y = plant.h(x_actual) + wgn(1, 1, noise_power);

        Y(k) = y;
        U(k) = u;
        DU(k) = info.du;
        D(k) = info.d_ext;
        V(k) = info.v;
        X(k, :) = x_actual';
    end

    results = struct('Y', Y, 'U', U, 'V', V, 'DU', DU, ...
                     'D', D, 'X', X, 'time', (0:N-1)' * Ts);
end
