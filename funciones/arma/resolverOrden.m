function orden = resolverOrden(ordenCfg, D, cfg, etiqueta)
% Completa el orden ARMA [p q] (EMG1, EMG2, ángulo): las filas NaN se estiman por BIC.

    orden = ordenCfg;
    nombres = {'EMG1', 'EMG2', 'Ángulo'};
    campos  = {'trE1', 'trE2', 'trAng'};

    for r = 1:3

        if any(isnan(orden(r, :)))

            seg = cell(numel(D), 1);

            for n = 1:numel(D)
                seg{n} = D(n).(campos{r})(1:cfg.ordenMuestras);
            end

            fprintf('Estimando orden ARMA de %s con %d archivos, %s (BIC sumado)...\n', nombres{r}, numel(D), etiqueta);

            [p, q, bic, combos, bics] = estimarOrdenARMA(seg, cfg.maxP, cfg.maxQ);

            orden(r, :) = [p q];

            fprintf('   %s -> ARMA(%d,0,%d)  BIC total = %.2f\n', nombres{r}, p, q, bic);

            % BIC: una diferencia mayor que ~10 es una victoria clara
            [~, ordB] = sort(bics);
            for j = 1:min(4, numel(ordB))
                fprintf('      %d) ARMA(%d,0,%d)  BIC = %.2f  (diferencia con la mejor = %.2f)\n', j, ...
                    combos(ordB(j), 1), combos(ordB(j), 2), bics(ordB(j)), bics(ordB(j)) - bics(ordB(1)));
            end

        end

    end

end
