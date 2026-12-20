function cfg = configuracion()
% Parametros de la corrida. Es el UNICO archivo que hay que editar para cambiar el experimento.
% Devuelve la estructura cfg ya validada. La usa main_loso_arma_emg.m.

    cfg = struct();

    cfg.carpetaDatos = '';          % vacío = se elige con una ventana

    % Sujetos usados en train y test. Sujetos 1 y 5 fuera por ahora (datos sospechosos); para incluirlos: 1:10
    cfg.sujetos      = [2 3 4 6 7 8 9 10];

    % Sesiones (una ventana cada una): entrenan y prueban con el mismo movimiento
    cfg.sesiones     = {'pronsup', 'flex'};
    cfg.movimientos  = {'pronsup', 'flex'};    % nombres en los archivos (no cambiar el orden)

    cfg.Fs           = 1024;
    cfg.W            = 50;          % muestras por bloque (ventana ARMA)
    cfg.H            = 50;          % horizonte: muestras hacia delante que se estiman
    cfg.paso         = 1;           % salto del bloque en test (1 = de una muestra en una)

    cfg.bloquesPorSujeto = 2000;    % bloques de entrenamiento por archivo train
    cfg.nivelObjetivo    = 'punto'; % 'punto' (ángulo en t+H) o 'media' (media de las próximas H)
    cfg.numArboles       = 100;

    % Envolvente: filtro exponencial (EMA) de |EMG|
    cfg.emaFcHz          = 20;      % frecuencia de corte del EMA (Hz)

    % Orden ARMA [p q] por fila: EMG1; EMG2; ángulo. NaN = se estima por BIC en cada sesión
    cfg.orden = [NaN NaN; NaN NaN; 2 0];
    cfg.ordenMuestras = 300;
    cfg.maxP = 4;
    cfg.maxQ = 4;

    % Modos: 'EMG' (puro, solo EMG), 'EMG_AR', 'EMG_ang', 'EMG_anc' (ver README)
    cfg.modos = {'EMG'};

    cfg.periodoAnclaS = 1;
    cfg.gananciaAncla = 1;

    etiquetasModo = struct('EMG', 'Ángulo EMG (puro)', ...
                           'EMG_AR', 'Ángulo EMG + pronóstico AR', ...
                           'EMG_ang', 'Ángulo EMG + AR + ángulo reciente', ...
                           'EMG_anc', sprintf('Ángulo EMG + ancla cada %g s', cfg.periodoAnclaS));
    cfg.etiquetas = cellfun(@(m) etiquetasModo.(m), cfg.modos, 'UniformOutput', false);

    % Modo puro: escalas (muestras) de las medias causales y ventana del nivel EMG
    cfg.escalasContexto = [25 100 250 500];
    cfg.escalaNivel     = 2000;

    cfg.mostrarFiguras = true;      % al terminar, deja las ventanas abiertas

    cfg.seed         = 42;
    cfg.usarCache    = false;       % false = no lee ni escribe caché
    cfg.carpetaSalida = 'resultados_loso_arma_emg';
    cfg.nBloquesLatencia = 50;      % bloques con que se mide la latencia en cada ronda

    cfg.metodoAR = 'yulewalker';    % 'yulewalker' (directo, solo si q = 0) o 'mle'
    cfg.bosqueRapido = true;        % recorrido propio de los árboles (verificado contra predict)

    cfg.lagMax  = 300;              % retraso máximo que se busca (muestras)
    cfg.lagPaso = 2;
    cfg.nJobs = -1;                 % -1 = todos los núcleos físicos

    if ~isnumeric(cfg.sujetos) || numel(unique(cfg.sujetos)) ~= numel(cfg.sujetos) || any(cfg.sujetos < 1) ...
            || any(cfg.sujetos ~= round(cfg.sujetos))
        error('cfg.sujetos debe ser una lista de numeros enteros positivos sin repetir, por ejemplo 1:10.');
    end
    if numel(cfg.sujetos) < 3
        error('Se necesitan al menos 3 sujetos (en cada ronda se entrena con todos menos uno).');
    end
    cfg.sujetos = cfg.sujetos(:)';

    if cfg.W < 2, error('W debe ser >= 2.'); end
    if cfg.H < 1 || cfg.H ~= round(cfg.H), error('H debe ser un entero >= 1.'); end
    if cfg.paso < 1 || cfg.paso ~= round(cfg.paso), error('paso debe ser un entero >= 1.'); end
    if ~any(strcmp(cfg.nivelObjetivo, {'punto','media'})), error('nivelObjetivo inválido.'); end
    if cfg.emaFcHz <= 0 || cfg.emaFcHz >= cfg.Fs / 2, error('cfg.emaFcHz debe estar entre 0 y Fs/2.'); end
    if ~all(ismember(cfg.sesiones, cfg.movimientos)), error('cfg.sesiones solo admite pronsup y flex.'); end

end
