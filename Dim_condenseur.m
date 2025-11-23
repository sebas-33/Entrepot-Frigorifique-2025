function [qair, Aair, Tasmel, Effair, Aair_1, Aair_2, Aair_3, Tas_1, Tas_2, Tas_3, iter, error] = Dim_condenseur(varargin)

% DIM_ECHANGEUR - Dimensionnement d'un condenseur à trois zones
%
% Syntaxe: [qair, Aair, Tasmel] = Dim_Echangeur(Name, Value, ...)
% Avec paramètres personnalisés
%   [qair, Aair, Tasmel, Effair, Aair_1, Aair_2, Aair_3, Tas_1, Tas_2, Tas_3, iter, error] = Dim_condenseur('Aff',false, 'Tae', 30, 'qfc', 0.15, 'Effair_1', 0.5);
%
% Sorties:
%   qair   - Débit massique d'air (kg/s)
%   Aair   - Surface d'échange côté air (m2)
%   Tasmel - Température de mélange de l'air en sortie (°C)

% Définition des paramètres par défaut
p = inputParser;
addParameter(p, 'Aff', false);         % Affichage (-)
addParameter(p, 'Tae', 35);           % Température air entrée (°C)
addParameter(p, 'Tfce_1', 55);        % Température fluide entrée zone 1 (°C)
addParameter(p, 'Tfce_2', 45);        % Température fluide entrée zone 2 (°C)
addParameter(p, 'Tfcs_3', 30);        % Température fluide sortie zone 3 (°C)
addParameter(p, 'Cpfcv', 925);        % Capacité calorifique vapeur (J/kg·K)
addParameter(p, 'Cpfcl', 1430);       % Capacité calorifique liquide (J/kg·K)
addParameter(p, 'Dhfclv', 160000);    % Enthalpie de changement de phase (J/kg)
addParameter(p, 'hair', 60);          % Coefficient transfert air (W/m2·K)
addParameter(p, 'Feff', 0.9);         % Rendement d'ailette (-)
addParameter(p, 'hfc_1', 100);        % Coefficient transfert fluide zone 1 (W/m2·K)
addParameter(p, 'hfc_2', 50000);      % Coefficient transfert fluide zone 2 (W/m2·K)
addParameter(p, 'hfc_3', 2000);       % Coefficient transfert fluide zone 3 (W/m2·K)
addParameter(p, 'RapAex', 2.0);       % Rapport surfaces Aair/Afc (-)
addParameter(p, 'Effair_1', 0.4);     % Efficacité air zone 1 (-)
addParameter(p, 'Effair_2', 0.4);     % Efficacité air zone 2 (-)
addParameter(p, 'Effair_3', 0.4);     % Efficacité air zone 3 (-)
addParameter(p, 'qfc', 0.1);          % Débit massique fluide (kg/s)

parse(p, varargin{:});
params = p.Results;

% Constante
Cpair = 1005; % Capacité calorifique de l'air (J/kg·K)

% Extraction des paramètres
Aff = params.Aff;
Tae = params.Tae;
Tfce_1 = params.Tfce_1;
Tfce_2 = params.Tfce_2;
Tfcs_3 = params.Tfcs_3;
Cpfcv = params.Cpfcv;
Cpfcl = params.Cpfcl;
Dhfclv = params.Dhfclv;
hair = params.hair;
Feff = params.Feff;
hfc_1 = params.hfc_1;
hfc_2 = params.hfc_2;
hfc_3 = params.hfc_3;
RapAex = params.RapAex;
Effair_1 = params.Effair_1;
Effair_2 = params.Effair_2;
Effair_3 = params.Effair_3;
qfc = params.qfc;

% Calcul des températures de sortie de l'air pour chaque zone
% Effair_1 = (Tas_1 - Tae) / (Tfce_1 - Tae)
Tas_1 = Tae + Effair_1 * (Tfce_1 - Tae);

% Effair_2 = (Tas_2 - Tae) / (Tfce_2 - Tae)
Tas_2 = Tae + Effair_2 * (Tfce_2 - Tae);

% Effair_3 = (Tas_3 - Tae) / (Tfce_3 - Tae)
% Tfce_3 = Tfcs_2 = Tfce_2 (changement de phase isotherme)
Tfce_3 = Tfce_2;
Tas_3 = Tae + Effair_3 * (Tfce_3 - Tae);

% Températures du fluide caloporteur
% Continuité: Tfcs_1 = Tfce_2
Tfcs_1 = Tfce_2;
% Changement de phase isotherme: Tfcs_2 = Tfce_2
Tfcs_2 = Tfce_2;

% Calcul du débit d'air à partir du bilan énergétique
% qair * Cpair * (Tasmel - Tae) = qfc * (Cpfcv*(Tfce_1-Tfcs_1) + Dhfclv + Cpfcl*(Tfce_3-Tfcs_3))
% Le fluide caloporteur se refroidit: Tfce_1 > Tfcs_1 et Tfce_3 > Tfcs_3
Q_fc = qfc * (Cpfcv * (Tfce_1 - Tfcs_1) + Dhfclv + Cpfcl * (Tfce_3 - Tfcs_3));

% Pour calculer qair, nous devons d'abord calculer Tasmel
% Tasmel = (Aair_1/Aair) * Tas_1 + (Aair_2/Aair) * Tas_2 + (Aair_3/Aair) * Tas_3
% qair_i = (Aair_i/Aair) * qair

% Méthode itérative pour résoudre le système
% Nous allons estimer les répartitions de surface et itérer

% Initialisation
tol = 1e-6;
max_iter = 1000;
qair_guess = Q_fc / (Cpair * 5); % Estimation initiale avec DT = 5°C

% Estimation initiale des surfaces (répartition égale)
Aair_1_guess = 1.0;
Aair_2_guess = 1.0;
Aair_3_guess = 1.0;

for iter = 1:max_iter
    qair = qair_guess;
    
    % Calcul des NUT pour chaque zone en fonction des surfaces
    % Loi NUT-efficacité pour courants croisés
    
    % Débits capacitifs du fluide caloporteur
    Cfc_1 = qfc * Cpfcv;
    Cfc_2 = inf;  % Changement de phase isotherme: Cmax -> infini
    Cfc_3 = qfc * Cpfcl;
    
    % Zone 1: Refroidissement vapeur
    Cair_1 = qair * Cpair;  % Débit capacitif total de l'air pour cette zone
    Cmin_1 = min(Cair_1, Cfc_1);
    Cmax_1 = max(Cair_1, Cfc_1);
    Cr_1 = Cmin_1 / Cmax_1;
    
    % Calcul du NUT à partir de l'efficacité pour courants croisés
    NUT_1 = fzero(@(nut) eff_courants_croises(nut, Cr_1) - Effair_1, [0.1, 10]);
    
    % Calcul de UA et de la surface
    UA_1 = NUT_1 * Cmin_1;
    % 1/UA = 1/(hair*Feff*Aair) + 1/(hfc*Afc)
    % Avec Aair/Afc = RapAex => Afc = Aair/RapAex
    % 1/UA = 1/(hair*Feff*Aair) + RapAex/(hfc*Aair)
    % UA = Aair / (1/(hair*Feff) + RapAex/hfc)
    Aair_1 = UA_1 * (1/(hair*Feff) + RapAex/hfc_1);
    
    % Zone 2: Condensation (changement de phase)
    % Cr -> 0 car Cmax -> infini
    % Eff = 1 - exp(-NUT)
    NUT_2 = -log(1 - Effair_2);
    Cmin_2 = qair * Cpair;
    UA_2 = NUT_2 * Cmin_2;
    Aair_2 = UA_2 * (1/(hair*Feff) + RapAex/hfc_2);
    
    % Zone 3: Sous-refroidissement liquide
    Cair_3 = qair * Cpair;
    Cmin_3 = min(Cair_3, Cfc_3);
    Cmax_3 = max(Cair_3, Cfc_3);
    Cr_3 = Cmin_3 / Cmax_3;
    
    NUT_3 = fzero(@(nut) eff_courants_croises(nut, Cr_3) - Effair_3, [0.1, 10]);
    UA_3 = NUT_3 * Cmin_3;
    Aair_3 = UA_3 * (1/(hair*Feff) + RapAex/hfc_3);
    
    % Surface totale
    Aair = Aair_1 + Aair_2 + Aair_3;
    
    % Répartition des débits d'air
    qair_1 = (Aair_1 / Aair) * qair;
    qair_2 = (Aair_2 / Aair) * qair;
    qair_3 = (Aair_3 / Aair) * qair;
    
    % Température de mélange
    Tasmel = (qair_1 / qair) * Tas_1 + (qair_2 / qair) * Tas_2 + (qair_3 / qair) * Tas_3;
    
    % Efficacité globale de refroidissement de l'air
    Effair = (Tasmel - Tae) / (Tfce_1 - Tae);
    
    % Bilan énergétique
    Q_air = qair * Cpair * (Tasmel - Tae);
    
    % Vérification de la convergence
    error = abs(Q_air - Q_fc) / Q_fc;
    
    if error < tol
        break;
    end
    
    % Mise à jour de qair
    qair_guess = Q_fc / (Cpair * (Tasmel - Tae));
end

if iter == max_iter
    warning('La convergence n''a pas été atteinte après %d itérations', max_iter);
end

% Affichage des résultats intermédiaires (optionnel)
if Aff
    fprintf('Résultats du dimensionnement:\n');
    fprintf('  Débit d''air: %.4f kg/s\n', qair);
    fprintf('  Surface d''échange air: %.4f m2\n', Aair);
    fprintf('  Température mélange air sortie: %.2f °C\n', Tasmel);
    fprintf('  Efficacité globale de l''air: %.4f\n', Effair);
    fprintf('  Répartition surfaces: Zone1=%.3f m2, Zone2=%.3f m2, Zone3=%.3f m2\n', Aair_1, Aair_2, Aair_3);
    fprintf('  Températures sortie air: Tas_1=%.2f°C, Tas_2=%.2f°C, Tas_3=%.2f°C\n', Tas_1, Tas_2, Tas_3);
    fprintf('  Nombre d''itérations: %d\n', iter);
    fprintf('  Erreur relative: %.2e\n', error);
end

end

% Fonction pour calculer l'efficacité en courants croisés
function eff = eff_courants_croises(NUT, Cr)
    % Relation NUT-efficacité pour courants croisés
    % Fluides non brassés (approximation)
    if Cr < 1e-6
        % Cas limite: Cr -> 0 (changement de phase)
        eff = 1 - exp(-NUT);
    else
        % Formule pour courants croisés (les deux fluides non brassés)
        eff = 1 - exp((1/Cr) * NUT^0.22 * (exp(-Cr * NUT^0.78) - 1));
    end
end