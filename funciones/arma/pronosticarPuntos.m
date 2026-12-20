function pr = pronosticarPuntos(ang, startsT, endsT, ARp, MAp, dNiv, H)
% Pronóstico de la muestra H pasos después del último dato de cada bloque (AR puro: recursión directa).

    nB = numel(startsT);
    qAng = size(MAp, 2);

    pr = NaN(nB, 1);

    usarRapido = (qAng == 0);

    if usarRapido

        for b = unique(round(linspace(1, nB, min(5, nB))))

            presample = ang(startsT(b):endsT(b));

            ref = pronosticarBloque(presample, ARp(b, :), zeros(1, 0), H, dNiv(b));
            rap = pronosticoARRapido(presample, ARp(b, :), H, dNiv(b));

            if ~isfinite(ref(end)) || abs(ref(end) - rap) > 1e-5 * max(1, abs(ref(end)))
                usarRapido = false;
                warning('El pronóstico rápido no coincide con forecast(); se usa el método general.');
                break;
            end

        end

    end

    if usarRapido

        for b = 1:nB
            pr(b) = pronosticoARRapido(ang(startsT(b):endsT(b)), ARp(b, :), H, dNiv(b));
        end

    else

        parfor b = 1:nB

            presample = ang(startsT(b):endsT(b)); %#ok<PFBNS>

            p = pronosticarBloque(presample, ARp(b, :), MAp(b, :), H, dNiv(b));

            pr(b) = p(end);

        end

    end

end
