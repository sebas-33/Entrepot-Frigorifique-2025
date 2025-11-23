function [TRN, qv, qvm3h, erreur, extrapolation] = taux_renouvellement_air_frigo(volume, affichage)
% TAUX_RENOUVELLEMENT_AIR_FRIGO Calcule le taux de renouvellement d'air 
% journalier dans un entrepôt frigorifique en fonction de son volume
%
% Syntaxe: 
%   [TRN, qv, qvm3h, erreur, extrapolation] = taux_renouvellement_air_frigo(volume, affichage)
%   [TRN, qv, qvm3h, erreur, extrapolation] = taux_renouvellement_air_frigo(volume)
%   [TRN, qv, qvm3h, erreur, extrapolation] = taux_renouvellement_air_frigo()
%
% Entrées:
%   volume    - Volume de l'entrepôt frigorifique (m³)
%               Par défaut: 5000 m³ si non spécifié
%   affichage - Booléen pour contrôler l'affichage des messages
%               true  : affiche les résultats détaillés (par défaut)
%               false : mode silencieux, pas d'affichage
%
% Sorties:
%   TRN           - Structure avec les taux de renouvellement journalier (vol/jour)
%                   TRN.min   : valeur minimale
%                   TRN.moy   : valeur moyenne
%                   TRN.max   : valeur maximale
%   qv            - Structure avec les débits volumiques (m³/s)
%                   qv.min, qv.moy, qv.max
%   qvm3h         - Structure avec les débits volumiques (m³/h)
%                   qvm3h.min, qvm3h.moy, qvm3h.max
%   erreur        - Code d'erreur:
%                   0 = Pas d'erreur, calcul nominal
%                   1 = Volume négatif ou nul
%                   2 = Volume non numérique
%   extrapolation - Indicateur d'extrapolation:
%                   0 = Interpolation (volume dans la plage 5-10000 m³)
%                   1 = Extrapolation basse (volume < 5 m³)
%                   2 = Extrapolation haute (volume > 10000 m³)
%
%   Toutes les valeurs de sortie sont arrondies à 3 chiffres significatifs
%
% Source: Valeurs extraites du manuel "Le Pohlmann - Manuel technique du froid"
%         (référence internationale pour le dimensionnement frigorifique)
%         Applicables aux chambres froides de conservation standard.
%         Pour tunnels de surgélation ou usage intensif, appliquer un 
%         coefficient multiplicateur de 1.5 à 2.
%         Pour conservation longue durée, appliquer un coefficient de 0.6.
%
% Plage de validité: 5 m³ à 10000 m³
%
% Exemples:
%   % Calcul avec affichage (par défaut)
%   [TRN, qv, qvm3h, err, extrap] = taux_renouvellement_air_frigo(1000);
%
%   % Calcul silencieux avec volume par défaut (5000 m³)
%   [TRN, qv, qvm3h, err, extrap] = taux_renouvellement_air_frigo([], false);
%
%   % Calcul silencieux avec volume spécifique
%   [TRN, qv, qvm3h, err, extrap] = taux_renouvellement_air_frigo(2500, false);
%   if err == 0 && extrap == 0
%       fprintf('Débit moyen: %.3g m³/h\n', qvm3h.moy);
%   end
%
% Date de création: 20 novembre 2025
% Auteur: Assistant Perplexity AI

    % Initialisation des codes de sortie
    erreur = 0;
    extrapolation = 0;

    % Gestion du volume par défaut
    if nargin < 1 || isempty(volume)
        volume = 5000;  % Volume par défaut: 5000 m³
        if nargin >= 2 && affichage
            fprintf('Info: Volume non spécifié, utilisation de la valeur par défaut: %.0f m³\n', volume);
        end
    end

    % Gestion de l'affichage par défaut
    if nargin < 2 || isempty(affichage)
        affichage = true;  % Affichage activé par défaut
    end

    % Validation des entrées
    if ~isnumeric(volume)
        erreur = 2;
        if affichage
            error('Erreur: Le volume doit être une valeur numérique.');
        end
        % Retourner des valeurs NaN en cas d'erreur
        TRN = struct('min', NaN, 'moy', NaN, 'max', NaN);
        qv = struct('min', NaN, 'moy', NaN, 'max', NaN);
        qvm3h = struct('min', NaN, 'moy', NaN, 'max', NaN);
        return;
    end

    if volume <= 0
        erreur = 1;
        if affichage
            error('Erreur: Le volume doit être strictement positif.');
        end
        % Retourner des valeurs NaN en cas d'erreur
        TRN = struct('min', NaN, 'moy', NaN, 'max', NaN);
        qv = struct('min', NaN, 'moy', NaN, 'max', NaN);
        qvm3h = struct('min', NaN, 'moy', NaN, 'max', NaN);
        return;
    end

    % Détection de l'extrapolation
    if volume < 5
        extrapolation = 1;
        if affichage
            warning('Volume inférieur à 5 m³. Résultats extrapolés (précision réduite).');
        end
    elseif volume > 10000
        extrapolation = 2;
        if affichage
            warning('Volume supérieur à 10000 m³. Résultats extrapolés (précision réduite).');
        end
    end

    % Données de référence issues du Pohlmann
    % [Volume (m³), TRN_min (vol/j), TRN_max (vol/j)]
    data = [
        5,    120,   180;
        10,   250,   310;
        25,   310,   380;
        50,   600,   700;
        75,   800,   900;
        100,  3.5,   4.0;
        200,  2.8,   3.2;
        500,  2.0,   2.5;
        1000, 1.5,   1.8;
        2000, 1.1,   1.4;
        5000, 0.7,   1.0;
        10000, 0.5,  0.8
    ];

    % Extraction des colonnes
    V_ref = data(:, 1);
    TRN_min_ref = data(:, 2);
    TRN_max_ref = data(:, 3);

    % Interpolation logarithmique (meilleure adaptation aux données)
    % pour tenir compte de la décroissance non-linéaire
    TRN_min_calc = interp1(log10(V_ref), TRN_min_ref, log10(volume), 'pchip', 'extrap');
    TRN_max_calc = interp1(log10(V_ref), TRN_max_ref, log10(volume), 'pchip', 'extrap');
    TRN_moy_calc = (TRN_min_calc + TRN_max_calc) / 2;

    % S'assurer que les valeurs sont positives
    TRN_min_calc = max(TRN_min_calc, 0.3);
    TRN_max_calc = max(TRN_max_calc, 0.4);
    TRN_moy_calc = max(TRN_moy_calc, 0.35);

    % Arrondir à 3 chiffres significatifs
    TRN.min = round_to_n_sig_figs(TRN_min_calc, 3);
    TRN.moy = round_to_n_sig_figs(TRN_moy_calc, 3);
    TRN.max = round_to_n_sig_figs(TRN_max_calc, 3);

    % Calcul des débits volumiques en m³/s
    % Débit = (Taux de renouvellement par jour × Volume) / (24 h × 3600 s)
    secondes_par_jour = 24 * 3600;

    qv_min_calc = (TRN.min * volume) / secondes_par_jour;
    qv_moy_calc = (TRN.moy * volume) / secondes_par_jour;
    qv_max_calc = (TRN.max * volume) / secondes_par_jour;

    % Arrondir à 3 chiffres significatifs
    qv.min = round_to_n_sig_figs(qv_min_calc, 3);
    qv.moy = round_to_n_sig_figs(qv_moy_calc, 3);
    qv.max = round_to_n_sig_figs(qv_max_calc, 3);

    % Calcul des débits volumiques en m³/h
    % Débit = (Taux de renouvellement par jour × Volume) / 24 h
    heures_par_jour = 24;

    qvm3h_min_calc = (TRN.min * volume) / heures_par_jour;
    qvm3h_moy_calc = (TRN.moy * volume) / heures_par_jour;
    qvm3h_max_calc = (TRN.max * volume) / heures_par_jour;

    % Arrondir à 3 chiffres significatifs
    qvm3h.min = round_to_n_sig_figs(qvm3h_min_calc, 3);
    qvm3h.moy = round_to_n_sig_figs(qvm3h_moy_calc, 3);
    qvm3h.max = round_to_n_sig_figs(qvm3h_max_calc, 3);

    % Affichage des résultats si demandé
    if affichage
        fprintf('\n=== TAUX DE RENOUVELLEMENT D''AIR - ENTREPÔT FRIGORIFIQUE ===\n');
        fprintf('Volume: %.3g m³\n', volume);

        % Afficher le statut
        if erreur == 0 && extrapolation == 0
            fprintf('Statut: Calcul nominal (interpolation)\n');
        elseif extrapolation == 1
            fprintf('Statut: Extrapolation basse (volume < 5 m³)\n');
        elseif extrapolation == 2
            fprintf('Statut: Extrapolation haute (volume > 10000 m³)\n');
        end

        fprintf('\nTaux de renouvellement journalier (vol/jour):\n');
        fprintf('  Minimum : %.3g\n', TRN.min);
        fprintf('  Moyen   : %.3g\n', TRN.moy);
        fprintf('  Maximum : %.3g\n', TRN.max);
        fprintf('\nDébit volumique (m³/s):\n');
        fprintf('  Minimum : %.3g\n', qv.min);
        fprintf('  Moyen   : %.3g\n', qv.moy);
        fprintf('  Maximum : %.3g\n', qv.max);
        fprintf('\nDébit volumique (m³/h):\n');
        fprintf('  Minimum : %.3g\n', qvm3h.min);
        fprintf('  Moyen   : %.3g\n', qvm3h.moy);
        fprintf('  Maximum : %.3g\n', qvm3h.max);
        fprintf('\nSource: Le Pohlmann - Manuel technique du froid\n');
        fprintf('Application: Chambre froide de conservation standard\n');
        fprintf('Précision: 3 chiffres significatifs\n');
        fprintf('=============================================================\n\n');
    end

end

function y = round_to_n_sig_figs(x, n)
    % Arrondit un nombre à n chiffres significatifs
    if x == 0
        y = 0;
    else
        order = floor(log10(abs(x)));
        y = round(x / 10^(order - n + 1)) * 10^(order - n + 1);
    end
end
