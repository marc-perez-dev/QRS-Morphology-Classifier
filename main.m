%% Análisis Morfológico y Clasificación de Complejos QRS
% Autor: Marc Pérez Roig (perezroig.marc.dev@gmail.com)
% Proyecto para el análisis de señales ECG y detección de arritmias.

% Configuración del entorno
close all; clear; clc;
addpath(genpath('src')); % Funciones propias
addpath(genpath('lib')); % Herramientas externas

% Carga del registro base
ECG = leedatos('data');
set(groot, 'defaultAxesFontSize', 14);
set(groot, 'defaultTextFontSize', 14);

%% 1. Preprocesamiento y Segmentación
fs = ECG.fs;
t = (0:length(ECG.senyal(1,:))-1)/fs;

figure('Name', 'Visualización Inicial ECG');
plot(t,ECG.senyal(1,:))
xlim([0 5])
hold on;
posiciones = t(ECG.R);
xline(posiciones, '--r', 'Label', 'Pico R');
title('Señal ECG Original con Anotaciones de Referencia');
xlabel('Tiempo (s)');
ylabel('Amplitud (mV)');
grid on;

latidos = enventanaQRS(ECG,80,80);

%% 2. Clasificación Morfológica Basada en Clustering
[tipo_QRS, patrones, num_complejos] = ClasificaComplejos(latidos);

% Evaluación frente a la Ground Truth (Etiquetas 'V' para latidos ventriculares)
GT_binaria = ECG.tipoQRS == 'V';
mis_patrones_binario = AsignacionAutomatica(tipo_QRS, GT_binaria);

%% 3. Evaluación de Rendimiento
GT = GT_binaria(:);
pred = mis_patrones_binario(:);

TP = sum((GT == 1) & (pred == 1));
TN = sum((GT == 0) & (pred == 0));
FP = sum((GT == 0) & (pred == 1));
FN = sum((GT == 1) & (pred == 0));

sensibilidad = TP / (TP + FN);
especificidad = TN / (TN + FP);

fprintf('--- Métricas de Clasificación ---\n');
fprintf('Aciertos Totales: %d\n', TP + TN);
fprintf('Sensibilidad: %.2f %%\n', sensibilidad * 100);
fprintf('Especificidad: %.2f %%\n', especificidad * 100);

figure;
confusionchart(categorical(GT, [0 1], {'Normal', 'Ventricular'}), ...
               categorical(pred, [0 1], {'Normal', 'Ventricular'}), ...
    'Title', 'Matriz de Confusión: Detección de Latidos Ventriculares', ...
    'RowSummary', 'row-normalized', ...
    'FontSize', 14);

%% 4. Análisis de Robustez frente a Jitter (Ruido en Alineación)
records = {'104', '105', '108', '109', '119', '200', '207', '208', '214', '215', '217', '223', '228', '233'};

% Evaluación en masa: Sin ruido vs Ruido ±16 muestras vs Corrección Algorítmica
[~, s_base] = analisisBatch(records);
[~, s_ruido] = analisisBatch(records, 16);
[~, s_corr] = analisisBatch(records, 16, true);

%% 5. Análisis Comparativo de Alineación (Butterfly Plot - Registro 105)
ECG_105 = leedatos(fullfile('data', '105.dat'));
fs_105 = ECG_105.fs;

% Extracción comparativa: Alineación original vs Corrección por energía local
[latidos_105_orig, ~] = enventanaQRS(ECG_105, 80, 80);
search_window_105 = round(0.04 * fs_105); 
R_corr_105 = CorrigeR(ECG_105.senyal, ECG_105.R, search_window_105);
ECG_105_corr = ECG_105;
ECG_105_corr.R = R_corr_105;
[latidos_105_corr, ~] = enventanaQRS(ECG_105_corr, 80, 80);

t_qrs_105 = (0:size(latidos_105_orig, 2)-1) - round(80/1000 * fs_105); 
figure('Name', 'Comparativa de Alineación de Complejos QRS');
subplot(2,1,1);
plot(t_qrs_105, latidos_105_orig', 'Color', [0.5 0.5 0.5 0.05]); hold on;
plot(t_qrs_105, mean(latidos_105_orig, 1), 'r', 'LineWidth', 2);
title('Alineación Original'); grid on;

subplot(2,1,2);
plot(t_qrs_105, latidos_105_corr', 'Color', [0.5 0.5 0.5 0.05]); hold on;
plot(t_qrs_105, mean(latidos_105_corr, 1), 'b', 'LineWidth', 2);
title('Alineación Corregida (Local Energy Maximization)'); grid on;

%% Ejercicio 4. Limitación del número de patrones
ECG = leedatos('data');
latidos = enventanaQRS(ECG,80,80);
[tipo_QRS, patrones, num_complejos] = ClasificaComplejos(latidos,0.99,5, ECG.fs); 
% Ponemos el umbral en 0.99 para conseguir más de 5 patrones
% La visualización solo aparece
% si se produce la reducción de patrones.

%% Ejercicio 5: Clasificación según características
ECG = leedatos('data');
latidos = enventanaQRS(ECG,80,80);

% 1. Extraer características de los latidos (Vpp, Área, Pendiente, Picos)
[features, names] = ExtraeCaracteristicas(latidos, ECG.fs);

% 2. Clasificar usando umbral de distancia (Features)
[tipo_QRS_feat, patrones_feat, num_complejos_feat] = ClasificaCaracteristicas(latidos, features, 1.0);

% 3. Asignación automática basada en Ground Truth
GT_binaria = (ECG.tipoQRS == 'V');
pred_feat = AsignacionAutomatica(tipo_QRS_feat, GT_binaria);

% 4. Cálculo de métricas
TP_f = sum((GT_binaria == 1) & (pred_feat == 1));
TN_f = sum((GT_binaria == 0) & (pred_feat == 0));
FP_f = sum((GT_binaria == 0) & (pred_feat == 1));
FN_f = sum((GT_binaria == 1) & (pred_feat == 0));

sens_f = TP_f / (TP_f + FN_f) * 100;
spec_f = TN_f / (TN_f + FP_f) * 100;

fprintf('Resultados (Características):\n');
fprintf('- Sensibilidad: %.2f %%\n', sens_f);
fprintf('- Especificidad: %.2f %%\n', spec_f);
fprintf('- Latidos clasificados en cada grupo: %s\n', mat2str(num_complejos_feat));

% Visualización opcional de los patrones promedio detectados
figure;
plot(patrones_feat');
title('Patrones promedio detectados (Features - Threshold)');
num_clusters = size(patrones_feat, 1);
nombres_clusters = arrayfun(@(x) sprintf('Clúster %d', x), 1:num_clusters, 'UniformOutput', false);
legend(nombres_clusters);
grid on;
%% Clasificación según características en masa
records = {'104', '105', '108', '109', '119', '200', '207', '208', '214', '215', '217', '223', '228', '233'};
% Vamos a repetir las pruebas en masa anteriores, pero con clasificación
% según features
% Sin ruido
[~, s_base_feat] = analisisBatch(records,[],[],'features');
% Con ruido
[~, s_ruido_feat] = analisisBatch(records,16,[],'features');
% Con corrección
[~, s_corr_feat] = analisisBatch(records,16,true,'features');

%% RESUMEN FINAL DE TODOS LOS EXPERIMENTOS
% Consolidamos todos los resultados en una única tabla para facilitar la comparación

escenarios_final = {
    'Corr - Original'; 'Corr - Ruido'; 'Corr - Corregido'; ...
    'Feat - Original'; 'Feat - Ruido'; 'Feat - Corregido'
};

correctos_final = [
    s_base.Correctos; s_ruido.Correctos; s_corr.Correctos; ...
    s_base_feat.Correctos; s_ruido_feat.Correctos; s_corr_feat.Correctos
];

sens_final = [
    s_base.Sensibilidad; s_ruido.Sensibilidad; s_corr.Sensibilidad; ...
    s_base_feat.Sensibilidad; s_ruido_feat.Sensibilidad; s_corr_feat.Sensibilidad
]; 

spec_final = [
    s_base.Especificidad; s_ruido.Especificidad; s_corr.Especificidad; ...
    s_base_feat.Especificidad; s_ruido_feat.Especificidad; s_corr_feat.Especificidad
]; 

fp_final = [
    s_base.FP; s_ruido.FP; s_corr.FP; ...
    s_base_feat.FP; s_ruido_feat.FP; s_corr_feat.FP
];

fn_final = [
    s_base.FN; s_ruido.FN; s_corr.FN; ...
    s_base_feat.FN; s_ruido_feat.FN; s_corr_feat.FN
];

T_final = table(escenarios_final, correctos_final, sens_final, spec_final, fp_final, fn_final, ...
    'VariableNames', {'Método_Escenario', 'Correctos', 'Sensibilidad_pct', 'Especificidad_pct', 'FP', 'FN'});

fprintf('TABLA RESUMEN FINAL DE RESULTADOS\n');
disp(T_final);

%% Ejercicio 6: Filtrado de la señal
ECG = leedatos(fullfile('data','100.dat'));
ECG_filtrado = FiltrarSenyal(ECG);
latidos = enventanaQRS(ECG_filtrado,80,80);
%%
[~, ~] = analisisBatch(records,[],[],'features',false); 

%% Ejercicio 7: Detección de Prematuros Supraventriculares (Rítmica vs Rítmica+Morfológica)

records_prematuros = {'100', '113', '233'};
v_mediana = 15;
u_premat = 0.85;

% 1. Detección rítmica pura (Original)
fprintf('\n=== EJECUTANDO DETECCIÓN RÍTMICA PURA ===\n');
[T_ritmo, stats_ritmo] = analisisBatchPrematuros(records_prematuros, v_mediana, u_premat, false);
%%
% 2. Detección rítmica + filtro morfológico (Mejorada)
fprintf('\n=== EJECUTANDO DETECCIÓN RÍTMICA + MORFOLÓGICA ===\n');
[T_morf, stats_morf] = analisisBatchPrematuros(records_prematuros, v_mediana, u_premat, true);

% 3. Tabla resumen comparativa global
Metodo = {'Rítmica Pura'; 'Rítmica + Morfología'};
Sensibilidad = [stats_ritmo.Sensibilidad; stats_morf.Sensibilidad];
Especificidad = [stats_ritmo.Especificidad; stats_morf.Especificidad];
Precision = [stats_ritmo.Precision; stats_morf.Precision];
FP_Totales = [stats_ritmo.FP; stats_morf.FP];

T_comparativa = table(Metodo, Sensibilidad, Especificidad, Precision, FP_Totales, ...
    'VariableNames', {'Metodo', 'Sensibilidad', 'Especificidad', 'Precisión', 'FP_Totales'});

fprintf('\nCOMPARATIVA GLOBAL DE MÉTODOS DE DETECCIÓN\n');
disp(T_comparativa);
% El uso de morfología reduce drásticamente los Falsos Positivos al filtrar las "V".

%% Ejercicio 8: Clasificación morfológica para discernir QRS normal vs bloqueos (L, R, B)
% Registros con bloqueos de rama especificados en el enunciado:
records_bloqueos = {'109', '111', '118', '124', '207', '212', '214'};

umbral = 1;
[T_bloqueos, stats_bloqueos] = analisisBatchGeneralizado(records_bloqueos, 'UmbralDist', umbral);
%% Dado que el algoritmo implementado es generalizado, probemos con todos los registros
% Listar todos los registros en la carpeta Señales
lista_archivos = dir(fullfile('data', '*.dat'));
records_totales = {lista_archivos.name};
% Quitar la extensión .dat
records_totales = cellfun(@(x) x(1:end-4), records_totales, 'UniformOutput', false);

% Excluir registros con problemas conocidos
records_totales = setdiff(records_totales, {'201', '231'}, 'stable');

umbral = 1.0;
[T_total, stats_total] = analisisBatchGeneralizado(records_totales, 'UmbralDist', umbral);
%% Añadimos FiltrarSenyal en analisisBatchGeneralizado
[T_total_filtrado, stats_total_filtrado] = analisisBatchGeneralizado(records_totales, 'UmbralDist', umbral, 'Filtrar', true);
%% Probemos a concatenar con el algoritmo de prematuros
[T_total_filtrado_ritmo, stats_total_filtrado_ritmo] = analisisBatchGeneralizado(records_totales, 'UmbralDist', umbral, 'Filtrar', true, 'UsarRitmo', true, 'RitmoVentana',10,'RitmoUmbral',0.85);





