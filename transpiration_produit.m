function [qm_eau_kg_s, perte_masse_pourcent_mois, erreur] = transpiration_produit(type_produit, masse_kg, temperature_C, HR_fraction, affichage)
% TRANSPIRATION_PRODUIT Calcule la transpiration (perte d'eau) des produits stockés
%
% Basé sur le Nouveau Pohlmann - Pertes de masse par évaporation
% La transpiration dépend fortement de l'humidité relative et de la ventilation.
%
% Syntaxe:
%   [qm_eau_kg_s, perte_masse_pourcent_mois, erreur] = transpiration_produit(type_produit, masse_kg, temperature_C, HR_fraction, affichage)
%
% Entrées:
%   type_produit   - Nom du produit (chaîne de caractères)
%   masse_kg       - Masse totale du produit [kg]
%   temperature_C  - Température de stockage [°C]
%   HR_fraction    - Humidité relative [0-1] (ex: 0.95 pour 95%)
%   affichage      - Booléen pour afficher les résultats (défaut: false)
%
% Sorties:
%   qm_eau_kg_s              - Débit de transpiration [kg/s]
%   perte_masse_pourcent_mois - Perte de masse mensuelle [%/mois]
%   erreur                    - 0=ok, 1=produit inconnu, 2=masse invalide, 
%                                3=temp invalide, 4=HR invalide
%
% Exemples:
%   % 100 tonnes de pommes à 1°C et 95% HR
%   [qm, perte, err] = transpiration_produit('pomme', 100000, 1, 0.95, true);
%
%   % Mode silencieux
%   [qm, perte, err] = transpiration_produit('tomate', 5000, 10, 0.90, false);
%
% Source: Nouveau Pohlmann - Pertes de masse en conservation
% Date: Novembre 2025

    % Gestion des paramètres par défaut
    if nargin < 5
        affichage = false;
    end
    
    % Initialisation
    erreur = 0;
    qm_eau_kg_s = 0;
    perte_masse_pourcent_mois = 0;
    
    % Validation des entrées
    if ~isnumeric(masse_kg) || masse_kg <= 0
        erreur = 2;
        if affichage
            warning('Masse invalide. Doit être > 0 kg');
        end
        return;
    end
    
    if ~isnumeric(temperature_C) || temperature_C < -5 || temperature_C > 30
        erreur = 3;
        if affichage
            warning('Température invalide. Domaine: -5°C à 30°C');
        end
        return;
    end
    
    if ~isnumeric(HR_fraction) || HR_fraction < 0.5 || HR_fraction > 1.0
        erreur = 4;
        if affichage
            warning('HR invalide. Domaine: 0.5 à 1.0 (50%% à 100%%)');
        end
        return;
    end
    
    % BASE DE DONNÉES - Nouveau Pohlmann
    % Format: {nom, HR_opt, perte_ref_%/mois à HR_opt, sensibilité_HR}
    % perte_ref = perte de masse à l'humidité optimale
    % sensibilité_HR = facteur multiplicatif si on s'éloigne de HR_opt
    
    produits = {
        % FRUITS
        'pomme',              0.95,  0.8,   2.5,  'Peau cirreuse protectrice';
        'poire',              0.93,  1.0,   2.8,  'Plus sensible que pomme';
        'banane',             0.92,  2.5,   3.5,  'Peau sensible au dessèchement';
        'orange',             0.90,  1.2,   2.0,  'Peau épaisse protectrice';
        'citron',             0.88,  1.0,   2.0,  'Peau épaisse';
        'raisin',             0.93,  0.8,   3.0,  'Rafles fragiles';
        'fraise',             0.95,  3.0,   4.0,  'Très sensible';
        'kiwi',               0.93,  1.5,   2.5,  'Peau duveteuse';
        'abricot',            0.92,  2.0,   3.2,  'Peau fine';
        'peche',              0.93,  2.2,   3.3,  'Peau duveteuse';
        'prune',              0.92,  1.8,   3.0,  'Peau avec pruine';
        'melon',              0.92,  2.0,   2.8,  'Écorce protectrice';
        
        % LÉGUMES FEUILLES
        'laitue',             0.97,  4.0,   5.0,  'Extrêmement sensible';
        'salade',             0.97,  4.0,   5.0,  'Extrêmement sensible';
        'epinard',            0.97,  3.5,   4.5,  'Très sensible';
        'chou',               0.95,  1.5,   3.0,  'Feuilles externes protectrices';
        'endive',             0.96,  2.5,   3.8,  'Sensible';
        
        % LÉGUMES FRUITS
        'tomate',             0.92,  2.5,   3.5,  'Peau fine';
        'concombre',          0.95,  2.0,   3.5,  'Peau cirreuse';
        'poivron',            0.93,  2.2,   3.2,  'Peau moyennement protectrice';
        'aubergine',          0.93,  2.0,   3.0,  'Peau brillante protectrice';
        
        % LÉGUMES RACINES
        'carotte',            0.95,  1.2,   2.5,  'Bonne résistance';
        'pomme_de_terre',     0.93,  0.5,   1.8,  'Peau subéreuse protectrice';
        'oignon',             0.75,  0.3,   1.5,  'Tuniques sèches très protectrices';
        'navet',              0.95,  1.5,   2.8,  'Sensibilité moyenne';
        'radis',              0.96,  2.0,   3.5,  'Peau fine';
        
        % LÉGUMES DIVERS
        'haricot_vert',       0.95,  3.0,   4.0,  'Très périssable';
        'petit_pois',         0.96,  3.5,   4.5,  'Très sensible';
        'mais_doux',          0.95,  2.5,   3.5,  'Périssable';
        'celeri',             0.96,  2.8,   3.8,  'Sensible';
        
        % VIANDES (non applicable - pas de transpiration au sens végétal)
        'boeuf',              0.90,  0.5,   1.0,  'Dessiccation surface';
        'porc',               0.90,  0.5,   1.0,  'Dessiccation surface';
        'agneau',             0.90,  0.5,   1.0,  'Dessiccation surface';
        'volaille',           0.90,  0.6,   1.2,  'Plus sensible';
        
        % POISSONS (exsudation)
        'cabillaud',          0.95,  1.0,   2.0,  'Exsudation + dessiccation';
        'saumon',             0.95,  1.0,   2.0,  'Exsudation + dessiccation';
        'sardine',            0.95,  1.2,   2.2,  'Très sensible';
        'colin',              0.95,  1.0,   2.0,  'Exsudation';
        'turbot',             0.95,  1.0,   2.0,  'Exsudation';
    };
    
    % Recherche du produit
    produit_lower = lower(strtrim(type_produit));
    idx = find(strcmpi(produit_lower, produits(:,1)), 1);
    
    if isempty(idx)
        erreur = 1;
        if affichage
            warning('Produit "%s" non trouvé dans la base de données', type_produit);
            fprintf('Produits disponibles:\n');
            for i = 1:size(produits, 1)
                fprintf('  - %s\n', produits{i,1});
            end
        end
        return;
    end
    
    % Extraction des données
    nom_produit = produits{idx, 1};
    HR_opt = produits{idx, 2};
    perte_ref_pourcent_mois = produits{idx, 3};
    sensibilite_HR = produits{idx, 4};
    notes = produits{idx, 5};
    
    % Calcul du facteur d'écart à l'humidité optimale
    % Plus on s'éloigne de HR_opt, plus la transpiration augmente
    ecart_HR = abs(HR_fraction - HR_opt);
    
    % Modèle de transpiration
    % Si HR < HR_opt : forte augmentation (air trop sec)
    % Si HR > HR_opt : légère augmentation (condensation/maladies)
    if HR_fraction < HR_opt
        % Air trop sec - forte transpiration
        facteur_HR = 1 + sensibilite_HR * ecart_HR;
    else
        % HR trop élevée - problèmes de condensation mais moins de transpiration
        facteur_HR = 1 + 0.5 * sensibilite_HR * ecart_HR;
    end
    
    % Facteur de température (effet mineur comparé à HR)
    % La transpiration augmente légèrement avec T
    T_ref = 5;  % °C
    facteur_T = 1 + 0.15 * (temperature_C - T_ref) / 10;
    facteur_T = max(0.7, min(1.5, facteur_T));  % Limites raisonnables
    
    % Perte de masse mensuelle corrigée
    perte_masse_pourcent_mois = perte_ref_pourcent_mois * facteur_HR * facteur_T;
    
    % Conversion en débit massique [kg/s]
    % Perte mensuelle en kg
    perte_kg_mois = (perte_masse_pourcent_mois / 100) * masse_kg;
    
    % Conversion en kg/s (1 mois ≈ 30 jours = 2,592,000 secondes)
    secondes_par_mois = 30 * 24 * 3600;
    qm_eau_kg_s = perte_kg_mois / secondes_par_mois;
    
    % Affichage
    if affichage
        fprintf('\n========================================================\n');
        fprintf('TRANSPIRATION (PERTE D''EAU) - %s\n', upper(nom_produit));
        fprintf('========================================================\n');
        fprintf('Masse stockée           : %.0f kg (%.1f tonnes)\n', masse_kg, masse_kg/1000);
        fprintf('Température de stockage : %.1f°C\n', temperature_C);
        fprintf('Humidité relative       : %.1f%%\n', HR_fraction*100);
        fprintf('Notes                   : %s\n', notes);
        fprintf('\n--- CONDITIONS OPTIMALES ---\n');
        fprintf('  HR optimale           : %.0f%%\n', HR_opt*100);
        fprintf('  Perte à HR optimale   : %.2f %% / mois\n', perte_ref_pourcent_mois);
        fprintf('\n--- FACTEURS DE CORRECTION ---\n');
        fprintf('  Écart à HR optimale   : %.1f%%\n', ecart_HR*100);
        fprintf('  Facteur HR            : %.2f\n', facteur_HR);
        fprintf('  Facteur température   : %.2f\n', facteur_T);
        fprintf('\n--- TRANSPIRATION CALCULÉE ---\n');
        fprintf('  Perte de masse        : %.2f %% / mois\n', perte_masse_pourcent_mois);
        fprintf('  Perte absolue         : %.1f kg / mois\n', perte_kg_mois);
        fprintf('  Débit d''eau           : %.6f kg/s\n', qm_eau_kg_s);
        fprintf('                         : %.2f kg/h\n', qm_eau_kg_s * 3600);
        fprintf('                         : %.1f kg/jour\n', qm_eau_kg_s * 86400);
        fprintf('========================================================\n\n');
        
        % Recommandations
        if perte_masse_pourcent_mois > 3
            fprintf('⚠️  ATTENTION: Perte de masse excessive!\n');
            fprintf('   - Vérifier l''humidité relative (cible: %.0f%%)\n', HR_opt*100);
            fprintf('   - Réduire la ventilation\n');
            fprintf('   - Utiliser des emballages perforés\n');
            fprintf('   - Limiter la durée de stockage\n\n');
        elseif perte_masse_pourcent_mois > 1.5
            fprintf('ℹ️  Perte de masse modérée\n');
            fprintf('   - Surveiller l''humidité (optimum: %.0f%%)\n', HR_opt*100);
            fprintf('   - Contrôle qualité régulier recommandé\n\n');
        else
            fprintf('✓  Perte de masse acceptable\n');
            fprintf('   - Conditions de stockage appropriées\n\n');
        end
        
        if HR_fraction < HR_opt - 0.05
            fprintf('💡 L''air est trop sec (HR actuelle: %.0f%%, optimale: %.0f%%)\n', ...
                HR_fraction*100, HR_opt*100);
            fprintf('   → Augmenter l''humidification\n\n');
        elseif HR_fraction > HR_opt + 0.05
            fprintf('💧 L''air est trop humide (HR actuelle: %.0f%%, optimale: %.0f%%)\n', ...
                HR_fraction*100, HR_opt*100);
            fprintf('   → Risque de condensation et maladies\n');
            fprintf('   → Améliorer la ventilation\n\n');
        end
    end
    
end