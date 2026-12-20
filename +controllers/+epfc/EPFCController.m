classdef EPFCController < handle
    properties
        linearization_method
        Ts
        N_model
        mu
        m
        q
        r
        psi
        u_min
        u_max
        beta
        Ni
        TOL
        is_programmed_ref

        plant

        v_prev
        y_pred
        u_prev
    end

    methods
        function obj = EPFCController(config)
            obj.linearization_method = config.linearization_method;
            obj.Ts = config.Ts;
            obj.N_model = config.N_model;
            obj.mu = config.mu(:)';
            obj.m = config.m(:)';
            obj.q = config.q(:)';
            obj.r = config.r(:)';
            obj.psi = config.psi(:)';
            obj.u_min = config.u_min;
            obj.u_max = config.u_max;
            obj.beta = config.beta;
            obj.Ni = config.Ni;
            obj.TOL = config.TOL;

            if isfield(config, 'is_programmed_ref')
                obj.is_programmed_ref = config.is_programmed_ref;
            else
                obj.is_programmed_ref = false;
            end

            if isfield(config, 'plant')
                obj.plant = config.plant;
            else
                obj.plant = systems.cart_spring_epfc();
            end

            obj.v_prev = obj.plant.u_to_v(config.x0, config.u0);
            obj.u_prev = config.u0;
            obj.y_pred = obj.plant.h(config.x0);
        end

        function [u_next, info] = step(obj, x_model, y_current, ref_now, ref_future)
            obj.u_prev = obj.plant.v_to_u(x_model, obj.v_prev);

            if strcmp(obj.linearization_method, 'jacobian')
                [A, B, C] = systems.linearize_in_v(obj.plant, x_model, obj.v_prev, obj.Ts);
                sys_d = ss(A, B, C, 0, obj.Ts);
                sr_all = step(sys_d, (0:obj.N_model) * obj.Ts);
                step_response = sr_all(2:end); % drop t = 0, so index i is i steps ahead
            elseif strcmp(obj.linearization_method, 'perturbation')
                step_response = systems.model.epfc.get_step_response_nonlinear(obj.plant, x_model, obj.v_prev, obj.Ts, obj.N_model);
            else
                error('Unknown linearization method');
            end

            G = obj.build_dynamic_matrix(step_response);
            Tmat = obj.build_dynamic_matrix(step_response);

            Ypast = zeros(max(obj.mu), 1);
            x_tmp = x_model;
            for t = 1:max(obj.mu)
                u_sim = obj.plant.v_to_u(x_tmp, obj.v_prev);
                x_tmp = obj.plant.f_model(x_tmp, u_sim, obj.Ts);
                Ypast(t) = obj.plant.h(x_tmp);
            end

            if obj.is_programmed_ref
                Yd = zeros(1, numel(obj.mu));
                for i = 1:numel(obj.mu)
                    idx = obj.mu(i);
                    if idx <= numel(ref_future)
                        ref_val = ref_future(idx);
                    else
                        ref_val = ref_future(end);
                    end
                    Yd(i) = obj.psi(i) * y_current + (1 - obj.psi(i)) * ref_val;
                end
            else
                Yd = obj.psi .* y_current + (1 - obj.psi) .* ref_now;
            end

            Ym = Ypast(obj.mu);
            d_ext = y_current - obj.y_pred;
            D_ext = d_ext * ones(numel(Ym), 1);

            % Input limits expressed in v. An infinite limit adds no constraint.
            % Sorted because v may decrease with u.
            v_limits = sort([obj.plant.u_to_v(x_model, obj.u_min), ...
                             obj.plant.u_to_v(x_model, obj.u_max)]);
            v_min = v_limits(1);
            v_max = v_limits(2);

            D_nl = zeros(numel(Ym), 1);
            dv = zeros(numel(obj.m), 1);

            for iter = 1:obj.Ni
                D_total = D_ext + D_nl;
                e = Yd(:) - Ym - D_total;

                Qmat = diag(obj.q);
                Rmat = diag(obj.r);
                H = G' * Qmat * G + Rmat;
                f = -G' * Qmat * e;

                T = tril(ones(numel(obj.m), numel(obj.m)));

                options = optimoptions('quadprog', 'Display', 'off');

                Aineq = [];
                bineq = [];
                if isfinite(v_max)
                    Aineq = [Aineq; T];
                    bineq = [bineq; (v_max - obj.v_prev) * ones(numel(obj.m), 1)];
                end
                if isfinite(v_min)
                    Aineq = [Aineq; -T];
                    bineq = [bineq; -(v_min - obj.v_prev) * ones(numel(obj.m), 1)];
                end
                dv = quadprog(H, f, Aineq, bineq, [], [], [], [], [], options);

                x_nl_tmp = x_model;
                Y_nl = zeros(numel(obj.mu), 1);
                for i = 1:max(obj.mu)
                    v_sim = obj.v_prev + sum(dv(obj.m <= i - 1));
                    u_sim = obj.plant.v_to_u(x_nl_tmp, v_sim);
                    x_nl_tmp = obj.plant.f_model(x_nl_tmp, u_sim, obj.Ts);
                    if any(obj.mu == i)
                        Y_nl(obj.mu == i) = obj.plant.h(x_nl_tmp);
                    end
                end

                Y_li = Tmat * dv + Ym;
                h = Y_nl - (Y_li + D_nl);
                D_nl_candidate = D_nl + obj.beta * h;

                if norm(D_nl_candidate - D_nl) < obj.TOL
                    D_nl = D_nl_candidate;
                    break;
                end

                D_nl = D_nl_candidate;
            end

            v = obj.v_prev + dv(1);
            u_next = obj.plant.v_to_u(x_model, v);

            x_pred = obj.plant.f_model(x_model, u_next, obj.Ts);
            obj.y_pred = obj.plant.h(x_pred);
            obj.v_prev = v;
            obj.u_prev = u_next;

            info = struct('dv', dv, 'du', dv(1), 'v', v, 'd_ext', d_ext, 'D_nl', D_nl);
        end
    end

    methods (Access = private)
        function G = build_dynamic_matrix(obj, step_response)
            G = zeros(numel(obj.mu), numel(obj.m));
            for i = 1:numel(obj.mu)
                for j = 1:numel(obj.m)
                    idx = obj.mu(i) - obj.m(j);
                    if idx > 0 && idx <= numel(step_response)
                        G(i, j) = step_response(idx);
                    else
                        G(i, j) = 0;
                    end
                end
            end
        end
    end
end
