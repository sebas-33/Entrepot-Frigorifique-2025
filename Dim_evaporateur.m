function [qair, Aair, Tasmel, Effair, Aair_1, Aair_2, Tas_1, Tas_2, iter, error] = Dim_evaporateur(varargin)

% DIM_EVAPORATEUR - Dimensionnement d'un évaporateur à deux zones
%
% Syntaxe: [qair, Aair, Tasmel] = Dim_evaporateur(Name, Value, ...)
% Avec paramètres personnalisés
%   [qair, Aair, Tasmel, Effair, Aair_1, Aair_2, Tas_1, Tas_2, iter, error] = Dim_evaporateur('Aff',false, 'Tae', 0, 'qfc', 0.15, 'Effair_1', 0.5);
%
% Sorties:
%   qair   - Débit massique d'air (kg/s)
%   Aair   - Surface d'échange côté air (m2)
%   Tasmel - Température de mélange de l'air en sortie (°C)
%   Effair - Efficacité globale de refroidissement de l'air (-)
%   Aair_1 - Surface d'échange zone 1 (m2)
%   Aair_2 - Surface d'échange zone 2 (m2)
%   Tas_1  - Température air sortie zone 1 (°C)
%   Tas_2  - Température air sortie zone 2 (°C)
%   iter   - Nombre d'itérations effectuées (-)
%   error  - Convergence atteinte (false) ou non (true) (booléen)

% Définition des paramètres par défaut
p = inputParser;
addParameter(p, 'Aff', false);         % Affichage (-)
addParameter(p, 'Tae', 0);             % Température air entrée (°C)
addParameter(p, 'Tfce_1', -10);        % Température fluide entrée zone 1 (°C)
addParameter(p, 'Tfcs_2', -5);         % Température fluide sortie zone 2 (°C)
addParameter(p, 'Cpfcv', 780);         % Capacité calorifique vapeur (J/kg·K)
addParameter(p, 'Dhfclv', 138000);     % Enthalpie de changement de phase (J/kg)
addParameter(p, 'hair', 60);           % Coefficient transfert air (W/m2·K)
addParameter(p, 'Feff', 0.9);          % Rendement d'ailette (-)
addParameter(p, 'hfc_1', 50000);       % Coefficient transfert fluide zone 1 (W/m2·K)
addParameter(p, 'hfc_2', 100);         % Coefficient transfert fluide zone 2 (W/m2·K)
addParameter(p, 'RapAex', 2.0);        % Rapport surfaces Aair/Afc (-)
addParameter(p, 'Effair_1', 0.4);      % Efficacité air zone 1 (-)
addParameter(p, 'Effair_2', 0.4);      % Efficacité air zone 2 (-)
addParameter(p, 'qfc', 0.1);           % Débit massique fluide (kg/s)

parse(p, varargin{:});
params = p.Results;

% Constante
Cpair = 1005; % Capacité calorifique de l'air (J/kg·K)

% Extraction des paramètres
Aff = params.Aff;
Tae = params.Tae;
Tfce_1 = params.Tfce_1;
Tfcs_2 = params.Tfcs_2;
Cpfcv = params.Cpfcv;
Dhfclv = params.Dhfclv;
hair = params.hair;
Feff = params.Feff;
hfc_1 = params.hfc_1;
hfc_2 = params.hfc_2;
RapAex = params.RapAex;
Effair_1 = params.Effair_1;
Effair_2 = params.Effair_2;
qfc = params.qfc;

% Calcul des températures de sortie de l'air pour chaque zone
% Pour l'évaporateur: l'air se refroidit (Tas < Tae)
% Effair_1 = (Tae - Tas_1) / (Tae - Tfce_1)
Tas_1 = Tae - Effair_1 * (Tae - Tfce_1);

% Effair_2 = (Tae - Tas_2) / (Tae - Tfce_2)
% Tfce_2 = Tfcs_1 (continuité)
% Tfce_1 = Tfcs_1 (changement de phase isotherme)
Tfce_2 = Tfce_1;
Tas_2 = Tae - Effair_2 * (Tae - Tfce_2);

% Températures du fluide caloporteur
% Changement de phase isotherme: Tfcs_1 = Tfce_1
Tfcs_1 = Tfce_1;

% Calcul du débit d'air à partir du bilan énergétique
% qair * Cpair * (Tae - Tasmel) = qfc * (Dhfclv + Cpfcv * (Tfcs_2 - Tfce_2))
% Le fluide caloporteur se réchauffe: Tfcs_2 > Tfce_2
Q_fc = qfc * (Dhfclv + Cpfcv * (Tfcs_2 - Tfce_2));

% Méthode itérative pour résoudre le système

% Initialisation
tol = 1e-6;
max_iter = 1000;
qair_guess = Q_fc / (Cpair * 5); % Estimation initiale avec DT = 5°C

for iter = 1:max_iter
    qair = qair_guess;
    
    % Calcul des NUT pour chaque zone en fonction des surfaces
    % Loi NUT-efficacité pour courants croisés
    
    % Débits capacitifs du fluide caloporteur
    Cfc_1 = inf;  % Changement de phase isotherme: Cmax -> infini
    Cfc_2 = qfc * Cpfcv;
    
    % Zone 1: Évaporation (changement de phase)
    % Cr -> 0 car Cmax -> infini
    % Eff = 1 - exp(-NUT)
    NUT_1 = -log(1 - Effair_1);
    Cmin_1 = qair * Cpair;
    UA_1 = NUT_1 * Cmin_1;
    % 1/UA = 1/(hair*Feff*Aair) + RapAex/(hfc*Aair)
    % UA = Aair / (1/(hair*Feff) + RapAex/hfc)
    Aair_1 = UA_1 * (1/(hair*Feff) + RapAex/hfc_1);
    
    % Zone 2: Surchauffe vapeur
    Cair_2 = qair * Cpair;
    Cmin_2 = min(Cair_2, Cfc_2);
    Cmax_2 = max(Cair_2, Cfc_2);
    Cr_2 = Cmin_2 / Cmax_2;
    
    % Calcul du NUT à partir de l'efficacité pour courants croisés
    NUT_2 = fzero(@(nut) eff_courants_croises(nut, Cr_2) - Effair_2, [0.1, 10]);
    UA_2 = NUT_2 * Cmin_2;
    Aair_2 = UA_2 * (1/(hair*Feff) + RapAex/hfc_2);
    
    % Surface totale
    Aair = Aair_1 + Aair_2;
    
    % Répartition des débits d'air
    qair_1 = (Aair_1 / Aair) * qair;
    qair_2 = (Aair_2 / Aair) * qair;
    
    % Température de mélange
    Tasmel = (qair_1 / qair) * Tas_1 + (qair_2 / qair) * Tas_2;
    
    % Efficacité globale de refroidissement de l'air
    Effair = (Tae - Tasmel) / (Tae - Tfce_1);
    
    % Bilan énergétique
    Q_air = qair * Cpair * (Tae - Tasmel);
    
    % Vérification de la convergence
    err_rel = abs(Q_air - Q_fc) / Q_fc;
    
    if err_rel < tol
        error = false;
        break;
    end
    
    % Mise à jour de qair
    qair_guess = Q_fc / (Cpair * (Tae - Tasmel));
end

if iter == max_iter
    warning('La convergence n''a pas été atteinte après %d itérations', max_iter);
    error = true;
else
    error = false;
end

% Affichage des résultats intermédiaires (optionnel)
if Aff
    fprintf('Résultats du dimensionnement:\n');
    fprintf('  Débit d''air: %.4f kg/s\n', qair);
    fprintf('  Surface d''échange air: %.4f m2\n', Aair);
    fprintf('  Température mélange air sortie: %.2f °C\n', Tasmel);
    fprintf('  Efficacité globale de l''air: %.4f\n', Effair);
    fprintf('  Répartition surfaces: Zone1=%.3f m2, Zone2=%.3f m2\n', Aair_1, Aair_2);
    fprintf('  Températures sortie air: Tas_1=%.2f°C, Tas_2=%.2f°C\n', Tas_1, Tas_2);
    fprintf('  Nombre d''itérations: %d\n', iter);
    fprintf('  Erreur relative: %.2e\n', err_rel);
    if error
        fprintf('  ATTENTION: Convergence non atteinte!\n');
    end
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