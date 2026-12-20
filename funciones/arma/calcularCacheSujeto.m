function c = calcularCacheSujeto(semilla, d, orden, cfg, rotulo)
% Calcula una vez lo que no depende del modelo:
%   - filas de entrenamiento (bloques aleatorios del archivo train)
%   - coeficientes ARMA de cada ventana del archivo test

    W = cfg.W;
    H = cfg.H;

    p1 = orden(1,1); q1 = orden(1,2);
    p2 = orden(2,1); q2 = orden(2,2);
    pA = orden(3,1); qA = orden(3,2);

    % Entrenamiento
    tArmaTr = tic;
    rng(semilla);
    c.seed = semilla;

    Ntr = numel(d.trAng);
    largoFut = max(W, H);
    maxInicio = Ntr - W - largoFut + 1;

    if maxInicio < 1
        error('El archivo train de %s es demasiado corto.', rotulo);
    end

    nB = cfg.bloquesPorSujeto;

    starts = randi(maxInicio, nB, 1);
    ends_  = starts + W - 1;

    startsFut = ends_ + 1;
    endsFut   = ends_ + W;

    [AR1, MA1, ok1] = ajustarBloquesChunk(d.trE1,  starts,    ends_,   p1, q1, cfg.metodoAR);
    [AR2, MA2, ok2] = ajustarBloquesChunk(d.trE2,  starts,    ends_,   p2, q2, cfg.metodoAR);
    [ARa, MAa, oka] = ajustarBloquesChunk(d.trAng, startsFut, endsFut, pA, qA, cfg.metodoAR);

    dNiv = NaN(nB, 1);

    for b = 1:nB

        mediaBloque = mean(d.trAng(starts(b):ends_(b)));

        if strcmp(cfg.nivelObjetivo, 'punto')
            dNiv(b) = d.trAng(ends_(b) + H) - mediaBloque;
        else
            dNiv(b) = mean(d.trAng(ends_(b)+1 : ends_(b)+H)) - mediaBloque;
        end

    end

    c.tr.X   = [AR1, MA1, AR2, MA2];
    c.tr.F   = estadisticosBloques9(d.trE1, d.trE2, d.trAng, starts, ends_);
    c.tr.ARa = ARa;
    c.tr.MAa = MAa;
    c.tr.dNiv = dNiv;
    c.tr.ok  = ok1 & ok2 & oka;
    c.segTr  = toc(tArmaTr);

    % Test (bloque deslizante)
    tArmaTe = tic;
    N = numel(d.teAng);

    startsT = (1 : cfg.paso : (N - W - H + 1))';
    endsT   = startsT + W - 1;

    [AR1t, MA1t, ok1t] = ajustarBloquesChunk(d.teE1, startsT, endsT, p1, q1, cfg.metodoAR);
    [AR2t, MA2t, ok2t] = ajustarBloquesChunk(d.teE2, startsT, endsT, p2, q2, cfg.metodoAR);

    c.te.X       = [AR1t, MA1t, AR2t, MA2t];
    c.te.ok      = ok1t & ok2t;
    c.te.F       = estadisticosBloques9(d.teE1, d.teE2, d.teAng, startsT, endsT);
    c.te.startsT = startsT;
    c.te.endsT   = endsT;
    c.te.N       = N;
    c.segTe      = toc(tArmaTe);

end
