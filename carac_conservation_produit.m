function [carac, erreur] = carac_conservation_produit(nom_produit, famille, affichage)
% carac_conservation_produit
% Retourne les caractéristiques thermiques, de conservation et la chaleur de respiration d'un aliment
% (frais/congelé/surgelé) selon le Nouveau Pohlmann et guides du froid.
%
% EXEMPLE :
%   [carac, err] = carac_conservation_produit('pomme', 'fruit', true);
%
% Entrées :
%   nom_produit  : nom du produit ('boeuf', 'cabillaud', 'pomme', ...)
%   famille      : 'viande', 'fruit', 'lacte', 'poisson', 'legume'
%   affichage    : booléen (true affiche synthèse), défaut = true
%
% Sortie :
%   carac        : structure avec tous les champs physiques et conservation + .q_respir_kJkg24h
%   erreur       : 0=ok, 1=produit inconnu, 2=famille inconnue
%
% Source : Nouveau Pohlmann, INRA, FAO, Ifip, FishBase

    if nargin<3, affichage = true; end
    erreur = 0;
    carac = [];

    %=== TABLEAU PRODUITS (avec chaleur de respiration kJ/kg/24h) ===%
    % Format: nom, t_cons, t_cong, t_surg, eau, c_frais, c_surg, l_fus, duree_f, duree_s, cat, q_respir
    DATA = struct;
    DATA.viande = {
'boeuf',     0, -1.5, -25, 68, 2.8, 1.5, 250, 28, 18, 'frais', 1.5;
'porc',      0, -1.5, -25, 66, 2.8, 1.45,240,14,12,'frais',1.35;
'agneau',    0, -1.6, -25, 67, 2.8, 1.5, 255, 16, 12, 'frais',1.4;
'volaille',  0, -1.7, -25, 69, 2.9, 1.6,  247, 8,  9, 'frais',1.6;
    };

    DATA.poisson = {
'cabillaud', -2, -2.0, -30, 81, 3.65, 1.80, 305, 5,10,'frais',0.7;
'colin',     -2, -2.0, -30, 81, 3.65, 1.80, 305, 6,10,'frais',0.7;
'saumon',    -2, -2.0, -30, 69, 3.5,  1.85, 280, 7, 7, 'frais',0.8;
'sardine',   -2, -1.8, -30, 72, 3.8,  1.90, 295, 3, 7, 'frais',0.9;
'turbot',    -2, -2.0, -30, 79, 3.6,  1.8,  310, 8,10, 'frais',0.7;
'crevette',  -2, -2.0, -30, 74, 4.0,  2.15, 290, 5, 6, 'frais',0.8;
'moule',     -1, -1.5, -25, 82, 3.95, 1.92, 300, 4, 4, 'frais',0.8;
    };

    DATA.fruit = {
'pomme',    2, -1.5, -20, 84, 3.75, 1.85, 295,180, 12, 'frais',8.5;
'poire',    2, -1.5, -20, 83, 3.70, 1.82, 290,120, 10, 'frais',7.8;
'raisin',   2, -1.7, -20, 81, 3.90, 1.95, 320, 60,  9, 'frais',7.3;
'banane', 12, -1.5, -18, 75, 3.90, 1.85, 250, 14,  6, 'frais',12;
'fraise',   2, -1.0, -20, 92, 4.10, 1.90, 275,  5, 10, 'frais',11;
'orange',   5, -0.9, -18, 86, 3.80, 1.90, 305, 60, 8, 'frais',8.0;
'citron',   8, -0.8, -18, 88, 3.80, 1.91, 303, 75, 8, 'frais',8.5;
'kiwi',     0, -1.5, -18, 83, 3.85, 1.94, 300,100, 8, 'frais',9.2
    };

    DATA.legume = {
'tomate',    8, -1.1, -18, 94, 4.00, 1.95, 260, 10, 8, 'frais',10;
'laitue',    2, -0.5, -18, 95, 4.10, 1.92, 270, 7,  6, 'frais',13;
'chou',      0, -0.8, -18, 90, 3.92, 1.91, 275, 40, 9, 'frais',5.2;
'carotte',   1, -1.0, -18, 89, 4.12, 1.91, 280, 50, 8, 'frais',3.8;
'oignon',    0, -0.5, -18, 89, 3.80, 1.90, 275,150,8, 'frais',2.5;
'pomme_de_terre',8,-1.6,-18,79,3.20,1.75,255,120,7,'frais',2.2;
'haricot_vert',4, -0.9, -18, 92, 4.15, 1.95, 288, 7, 6,'frais',7.7
    };

    DATA.lacte = {
'lait', 2, -0.5, -18, 87, 3.93, 2.0, 330,  5, 4,  'frais',0.2;
'beurre',4, -4.5, -18, 16, 2.10, 1.60, 100, 90, 7,  'frais',0.03;
'fromage_emmental',4,-3.0,-20,45,2.62,1.60,160,90,7,'frais',0.07;
'fromage_camembert',4,-2.5,-20,55,2.70,1.60,160,30,6,'frais',0.09;
'yaourt',4, -1.0, -18, 82, 3.90, 1.90, 300, 20, 6,  'frais',0.06
    };

    familles = fieldnames(DATA);
    if ~any(strcmpi(famille, familles))
        erreur = 2;
        if affichage
            warning('Famille non reconnue. Essayez : viande, poisson, fruit, legume, lacte');
        end
        return;
    end

    T = DATA.(lower(famille));
    row = find(strcmpi(nom_produit, T(:,1)), 1);
    if isempty(row)
        erreur = 1;
        if affichage
            warning('Produit inconnu dans la famille "%s".', famille);
            disp('Produits possibles : '); disp(T(:,1)');
        end
        return;
    end

    carac.t_conservation            = T{row,2};   % [°C]
    carac.t_congelation             = T{row,3};
    carac.t_surgelage               = T{row,4};
    carac.teneur_eau                = T{row,5};   % [%]
    carac.c_frais                   = T{row,6};   % [kJ/kg.K]
    carac.c_surg                    = T{row,7};   % [kJ/kg.K]
    carac.l_fusion                  = T{row,8};   % [kJ/kg]
    carac.duree_conservation_frais  = T{row,9};   % [jours]
    carac.duree_conservation_surg   = T{row,10};  % [mois]
    carac.categorie_stockage        = T{row,11};  % texte
    carac.q_respir_kJkg24h          = T{row,12};  % chaleur de respiration (kJ/kg/24h)

    if affichage
        fprintf('\n--- Caractéristiques %s (%s) ---\n', nom_produit, famille);
        fprintf('Stock frais   : %2.1f°C\n', carac.t_conservation);
        fprintf('Congélation   : %2.1f°C  | Surgelé : %2.1f°C\n', carac.t_congelation, carac.t_surgelage);
        fprintf('Eau           : %2.0f %%\n', carac.teneur_eau);
        fprintf('c_frais/c_surg: %.2f / %.2f kJ/kg.K\n', carac.c_frais, carac.c_surg);
        fprintf('Latente fusion: %3g kJ/kg\n', carac.l_fusion);
        fprintf('Durée max (frais/surg): %g j  /  %g mois\n', carac.duree_conservation_frais, carac.duree_conservation_surg);
        fprintf('Catégorie     : %s\n', carac.categorie_stockage);
        fprintf('Chaleur respiration : %.2f kJ/kg/24h\n', carac.q_respir_kJkg24h);
        fprintf('------------------------------------------\n');
    end
end
