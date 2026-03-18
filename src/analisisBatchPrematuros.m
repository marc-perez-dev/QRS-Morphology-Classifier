function [T, statsGlobal] = analisisBatchPrematuros(records, ventana_mediana, umbral_prematuridad, usar_morfologia)
% ANALISISBATCHPREMATUROS: Análisis por lotes de la detección de prematuros mediante ritmo.
%
% Entradas:
%   records: Celda con los nombres de los registros (ej. {'100', '113', '233'})
%   ventana_mediana: Ventana para el cálculo de la rítmica (def: 10)
%   umbral_prematuridad: Factor de reducción de RR (def: 0.8)
%   usar_morfologia: Booleano para usar filtrado morfológico (def: true)

if nargin < 2 || isempty(ventana_mediana), ventana_mediana = 10; end
if nargin < 3 || isempty(umbral_prematuridad), umbral_prematuridad = 0.8; end
if nargin < 4 || isempty(usar_morfologia), usar_morfologia = true; end

n_records = length(records);
n_total = zeros(n_records, 1);
n_Prematuros_gt = zeros(n_records, 1);
tp_vec = zeros(n_records, 1);
tn_vec = zeros(n_records, 1);
fp_vec = zeros(n_records, 1);
fn_vec = zeros(n_records, 1);
sens_vec = zeros(n_records, 1);
spec_vec = zeros(n_records, 1);
ppv_vec = zeros(n_records, 1);

all_GT = [];
all_pred = [];

for i = 1:n_records
    fpath = fullfile('data', [records{i} '.dat']);
    ECG = leedatos(fpath);
    
    % 1. Detectar rítmicamente (ahora con opción morfológica)
    indices_detectados = DetectaPrematurosRritmico(ECG, ventana_mediana, umbral_prematuridad, usar_morfologia);
    
    % 2. Crear Ground Truth (GT) para Prematuros ('A' o 'a')
    gt_mask = (ECG.tipoQRS == 'A') | (ECG.tipoQRS == 'a');
    
    % 3. Crear vector de predicción binario basado en los índices detectados
    pred_mask = false(size(gt_mask));
    pred_mask(indices_detectados) = true;
    
    % 4. Guardar para métricas globales
    all_GT = [all_GT; gt_mask(:)];
    all_pred = [all_pred; pred_mask(:)];
    
    % 5. Métricas por registro
    n_total(i) = length(gt_mask);
    n_Prematuros_gt(i) = sum(gt_mask);
    
    tp = sum(gt_mask & pred_mask);
    tn = sum(~gt_mask & ~pred_mask);
    fp = sum(~gt_mask & pred_mask);
    fn = sum(gt_mask & ~pred_mask);
    
    tp_vec(i) = tp;
    tn_vec(i) = tn;
    fp_vec(i) = fp;
    fn_vec(i) = fn;
    
    if (tp + fn) > 0
        sens_vec(i) = (tp / (tp + fn)) * 100;
    else
        sens_vec(i) = 100;
    end
    
    if (tn + fp) > 0
        spec_vec(i) = (tn / (tn + fp)) * 100;
    else
        spec_vec(i) = 100;
    end

    if (tp + fp) > 0
        ppv_vec(i) = (tp / (tp + fp)) * 100;
    else
        ppv_vec(i) = 100;
    end
end

% Crear tabla de resultados
T = table(records', n_total, n_Prematuros_gt, tp_vec, fp_vec, fn_vec, sens_vec, spec_vec, ppv_vec, ...
    'VariableNames', {'Registro', 'Total_Latidos', 'Premat_GT', 'TP', 'FP', 'FN', 'Sens_pct', 'Spec_pct', 'Prec_pct'});

if usar_morfologia
    fprintf('\n--- RESULTADOS DETECCIÓN RÍTMICA + MORFOLÓGICA (Exclusión V) ---\n');
else
    fprintf('\n--- RESULTADOS DETECCIÓN RÍTMICA PURA (Original) ---\n');
end
disp(T);

% Métricas Globales
tp_total = sum(tp_vec);
tn_total = sum(tn_vec);
fp_total = sum(fp_vec);
fn_total = sum(fn_vec);

statsGlobal.Sensibilidad = (tp_total / (tp_total + fn_total)) * 100;
statsGlobal.Especificidad = (tn_total / (tn_total + fp_total)) * 100;
statsGlobal.Precision = (tp_total / (tp_total + fp_total)) * 100;
statsGlobal.TP = tp_total;
statsGlobal.TN = tn_total;
statsGlobal.FP = fp_total;
statsGlobal.FN = fn_total;

fprintf('\n--- RESUMEN GLOBAL ---\n');
fprintf('Sensibilidad Total: %.2f%%\n', statsGlobal.Sensibilidad);
fprintf('Especificidad Total: %.2f%%\n', statsGlobal.Especificidad);
fprintf('Precisión (PPV) Total: %.2f%%\n', statsGlobal.Precision);
fprintf('Total Falsos Positivos: %d\n', statsGlobal.FP);

% Visualización de matriz de confusión global
figure;
gt_cat = categorical(all_GT, [0 1], {'Normal/Otro', 'Prematuro'});
pred_cat = categorical(all_pred, [0 1], {'Normal/Otro', 'Prematuro'});
chart_title = 'Detección Rítmica';
if usar_morfologia, chart_title = [chart_title ' + Morfológica']; end

full_title = sprintf('Matriz de Confusión Global - %s\n(Ventana: %d, Umbral: %.2f)', ...
    chart_title, ventana_mediana, umbral_prematuridad);

confusionchart(gt_cat, pred_cat, 'Title', full_title, 'FontSize', 20);

end
