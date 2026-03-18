function [B,A]=fnotch(fs,fd);
%[B,A,fsignal]=fnotch(fs,fd,rep);
%
% Función que calcula los coeficientes de un filtro notch
% 
% fd:frecuencia a eliminar;
% fs:frecuencia de muestreo;
% rep:si es 1 representamos la respuesta del filtro en módulo
% 
%--------------------------------------------------
w = fd/(fs/2)*pi;
B = [1 -2*cos(w) 1];      
A = [1 -2*0.9825*cos(w) 0.9825^2];
%figure;zplane(B,A);pause
%figure;freqz(B,A,700,fs);pause
dc=1/(1-0.9825+0.9825^2); %ganancia en continua del filtro
%fsignal2=filter(B,A,signal); %se¤al sin la compensaci¢n de las primeras muestras
B = B/dc;
