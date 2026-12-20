function B = prepararBosqueRapido(modelo, Zcheck)
% Convierte los árboles de MATLAB en matrices para recorrerlos sin predict()
% (con UNA fila, predict() pierde casi todo el tiempo validando entradas).
% Regla por nodo: x(j) < corte va a la izquierda, si no a la derecha. B.valido solo si coincide con predict() en Zcheck.

    B = struct('valido', false, 'difMax', NaN, 'MB', NaN);

    try

        T  = modelo.Trained;
        nT = numel(T);
        nN = zeros(nT, 1);

        for t = 1:nT
            nN(t) = numel(T{t}.NodeMean);
        end

        mx  = max(nN);
        cut = zeros(mx, nT);
        idx = ones(mx, nT, 'int32');
        c1  = zeros(mx, nT, 'int32');
        c2  = zeros(mx, nT, 'int32');
        val = zeros(mx, nT);

        for t = 1:nT

            tr = T{t};
            n  = nN(t);
            ch = tr.Children;                 % n-por-2; 0 en las hojas
            ci = tr.CutPredictorIndex;
            cp = tr.CutPoint;
            ramas = tr.IsBranchNode;

            if any(~strcmp(tr.CutType(ramas), 'continuous'))
                error('Hay cortes categóricos: no se puede usar el recorrido rápido.');
            end

            c1(1:n, t) = int32(ch(:, 1));
            c2(1:n, t) = int32(ch(:, 2));
            ci(~ramas) = 1;                   % en hojas no se usa; valor válido
            idx(1:n, t) = int32(max(ci(:), 1));
            cp(~ramas) = 0;
            cut(1:n, t) = cp(:);
            val(1:n, t) = tr.NodeMean(:);

        end

        B.nT  = nT;
        B.mx  = mx;
        B.cut = cut(:);
        B.idx = idx(:);
        B.c1  = c1(:);
        B.c2  = c2(:);
        B.val = val(:);
        B.off = (0:nT-1)' * mx;               % desplazamiento de cada columna

        % pesos de cada árbol (en 'Bag' todos iguales)
        w = ones(nT, 1);
        try
            if numel(modelo.TrainedWeights) == nT, w = double(modelo.TrainedWeights(:)); end
        catch
        end
        B.w = w / sum(w);

        info = whos('B');
        B.MB = info.bytes / 1e6;

        if nargin >= 2 && ~isempty(Zcheck)
            nC = size(Zcheck, 1);
            d = zeros(nC, 1);
            ref = predict(modelo, Zcheck);
            for i = 1:nC
                d(i) = abs(predecirBosqueRapido(B, Zcheck(i, :)) - ref(i));
            end
            B.difMax = max(d);
            B.valido = B.difMax < 1e-6;

            if ~B.valido
                % diagnóstico: recorrido propio vs promedio del bosque
                nD = min(5, nC);
                dRec = zeros(nD, 1);
                dEns = zeros(nD, 1);
                for i = 1:nD
                    pt = zeros(nT, 1);
                    for t = 1:nT
                        pt(t) = predict(T{t}, Zcheck(i, :));
                    end
                    dRec(i) = abs(predecirBosqueRapido(B, Zcheck(i, :)) - B.w' * pt);
                    dEns(i) = abs(B.w' * pt - ref(i));
                end
                warning(['Bosque rápido NO coincide con predict (dif. máx = %.3g; en %d de %d filas > 1e-6). ' ...
                    'Mi recorrido vs promedio de predict de cada árbol: %.3g | promedio de árboles vs predict del bosque: %.3g. ' ...
                    'Se usará predict().'], B.difMax, sum(d > 1e-6), nC, max(dRec), max(dEns));
            end
        end

    catch ME
        warning('No se pudo preparar el bosque rápido (%s). Se usará predict().', ME.message);
        B.valido = false;
    end

end
