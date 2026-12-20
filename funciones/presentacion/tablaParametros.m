function filas = tablaParametros(cfg, orden, titSes, mov, nArchTrain, nTrab)
% Filas de la tabla de parametros establecidos de una sesion (consola y pestana).

    filas = {
        'Sesión', titSes;
        'Movimiento de entrenamiento y prueba', mov;
        'Validación', 'Leave-one-subject-out (se entrena con los demás sujetos, se prueba con el sujeto excluido)';
        'Sujetos', mat2str(cfg.sujetos);
        'Frecuencia de muestreo Fs (Hz)', sprintf('%d', cfg.Fs);
        'Ventana del bloque W (muestras)', sprintf('%d (%.1f ms)', cfg.W, 1000 * cfg.W / cfg.Fs);
        'Horizonte H (muestras)', sprintf('%d (%.1f ms)', cfg.H, 1000 * cfg.H / cfg.Fs);
        'Salto del bloque en prueba (muestras)', sprintf('%d', cfg.paso);
        'Bloques de entrenamiento por archivo', sprintf('%d', cfg.bloquesPorSujeto);
        'Archivos train en cada ronda', sprintf('%d  (%d filas aprox.)', nArchTrain, nArchTrain * cfg.bloquesPorSujeto);
        'Objetivo del nivel', cfg.nivelObjetivo;
        'Envolvente', textoEnvolvente(cfg);
        'Orden ARMA EMG1 / EMG2 / ángulo', sprintf('(%d,0,%d) / (%d,0,%d) / (%d,0,%d)', orden(1,1), orden(1,2), orden(2,1), orden(2,2), orden(3,1), orden(3,2));
        'Origen del orden ARMA', 'BIC con los archivos train de esta sesión';
        'Estimación de coeficientes AR', cfg.metodoAR;
        'Modo(s)', strjoin(cfg.etiquetas, ' ; ');
        'Escalas de medias multiescala (muestras)', mat2str(cfg.escalasContexto);
        'Ventana del nivel EMG (muestras)', sprintf('%d', cfg.escalaNivel);
        'Modelo', sprintf('Random Forest (Bag), %d árboles', cfg.numArboles);
        'Normalización', 'Ninguna (sin z-score ni min-max)';
        'Semilla base', sprintf('%d (cada archivo: semilla + sujeto + 100 si es flexión)', cfg.seed);
        'Bosque rápido', ternario(cfg.bosqueRapido, 'sí (verificado contra predict)', 'no');
        'Trabajadores paralelos', sprintf('%d', nTrab)};

end
