%%
clear all;
L = 1;          % Distance entre la charge et le palan 1 (m)
Kx=0.32;              % Gain du systeme ((m/s)/V) déterminé au labo 5
TauX = 0.11;        % Constante de temps du systeme (s) déterminé au labo 5

PAR_PAL1_IDENT;
ETAT_PAL_IDENT;
%Transfert vers ssystème discret avec c2d
Tech = 0.0002; %s
sysc = ss(A,B,C,D);
sysd = c2d(sysc,Tech);
F = sysd.A;
G = sysd.B;
C = sysd.C;
D = sysd.D;
% Setup de la simulation
xd = [0.5 0 0 0]';
Tech_string = '0.0002';
Kr = [9.0560    4.5832  -13.7344    0.1];
xd_ref = 0.5;
s = tf('s');
% Calcul des parametres du generateur
zeta=1;
wn=10;
k1 = 2*zeta/wn;
k2 = 1/wn^2;
% Fonctions de transfert continu
H_pos = 1/(k2*s^2 + k1*s + 1);
H_vit = s/(k2*s^2 + k1*s + 1);
% Transformation en discret
H_pos_d = c2d(H_pos, Tech);
H_vit_d = c2d(H_vit, Tech);
xres = 1/45000;
xdot_res = xres/Tech;
theta_res = 2*pi/(4000);
thetadot_res = theta_res/Tech;

% Filtre de Kalman
%constantes
c1 =0.1;
c2=10;
%Matrices
Ck = [1 0 0 0; 0 0 1 0];
Lk = eye(4);
Qf = diag([0 2 0 2]); %matrice Qf de l'enonce
Rf = diag([xres^2*c1 theta_res^2*c2]);

Kf = dlqe(F,Lk,Ck,Qf,Rf);

model ='Simulateur_palan_complet';
open_system(model);
modelConfig = getActiveConfigSet(model);
simConfig = copy(modelConfig);
set_param(simConfig, StopTime = '20');
%set_param(simConfig, StopTime = '0.37'); %test en BF
set_param(simConfig,'SolverType', 'Fixed-step');
set_param(simConfig, 'FixedStep', Tech_string);
set_param(simConfig,'SolverName', 'FixedStepDiscrete');
%controle de la switch
blk    = [model '/Manual Switch'];
% set_param(blk, 'sw', '1'); % 1 en boucle ouverte
%set_param(blk, 'sw', '0'); % 0 en boucle fermee
% Simulation
% out = sim(model,simConfig);

%% Placement des poles
set_param(blk, 'sw', '0'); % 0 en boucle fermee
Gain_pole = [];
Performance = [];
for R = 1:3:10
    poles_des = [-R, -1.01*R, -R*(cos(pi/4)+1i*sin(pi/4)), -R*(cos(pi/4)-1i*sin(pi/4))];
    z_des = exp(poles_des*Tech);
    K = place(F,G, z_des);
    poles_bf = eig(F-G*K);
    % Gain_pole = [Gain_pole; R K poles_bf'];
    % writematrix(Resultat,"Tableau_1_gain&pole.xlsx")

    %gain Kr
    Kr = K;

    out = sim(model,simConfig);
    figure
    plot_sim(out);
    sgtitle(sprintf('Placement de pôles avec R = %.2f', R))

    t = out.modele(:,1);
    % info_x = stepinfo(out.ScopeData1(:,2),t);
    % info_y =stepinfo(out.ScopeData1(:,6),t);
    % info_u =stepinfo(out.ScopeData(:,2),t);
    % info_theta =stepinfo(out.ScopeData1(:,4),t);
    % temps_rep_2_x = info_x.SettlingTime;
    % temps_rep_2_y = info_y.SettlingTime;
    % depassement_x = info_x.Overshoot;
    % depassement_y = info_y.Overshoot;
    % peak_x = info_x.Peak;
    % peak_y = info_y.Peak;
    % peak_u = info_u.Peak;
    % peak_theta = info_theta.Peak;

    % Performance = [Performance; R temps_rep_2_y temps_rep_2_x peak_y peak_x peak_theta peak_u depassement_y depassement_x];
end
% %%
% T_performance = array2table(Performance, ...
%     'VariableNames', {'R', 'Temps_rep_y', 'Temps_rep_x1', ...
%     'ymax', 'x1max', 'thetamax', 'umax', ...
%     'Dep_y', 'Dep_x1'});
%
% T_K_poles = array2table(Gain_pole, ...
%     'VariableNames', {'R', 'K1', 'K2', ...
%     'K3', 'K4', 'p_bf1', 'p_bf2', ...
%     'p_bf3', 'p_bf4'});
%
% % Exporter vers Excel
% writetable(T_performance, 'Performance_placement_poles.xlsx');
% writetable(T_K_poles, 'Gains_poles_placement_poles.xlsx');
%
% % save("Gain_pole","Gain_pole")
% % save("Performance","Performance")



%% LQR

q1=10;
q2=0;
q3=10;
q4=0;
Gain_pole_LQR = [];
Performance_LQR = [];
for r1 = [0.1,0.5,1,4,10]

    Q = [q1 0 0 0; 0 q2 0 0; 0 0 q3 0; 0 0 0 q4];
    R = r1;
    [K,P,poles_lqr] = dlqr(F,G,Q,R);

    %K = (1/(G'*G+R))*(G'*P*F);

    poles_bf = eig(F-G*K);
    % Gain_pole_LQR = [Gain_pole_LQR; R K poles_bf'];
    %gain Kr
    Kr = K;
    out = sim(model,simConfig);

    % t = out.ScopeData(:,1);
    % info_x = stepinfo(out.ScopeData1(:,2),t);
    % info_y =stepinfo(out.ScopeData1(:,6),t);
    % info_u =stepinfo(out.ScopeData(:,2),t);
    % info_theta =stepinfo(out.ScopeData1(:,4),t);
    % temps_rep_2_x = info_x.SettlingTime;
    % temps_rep_2_y = info_y.SettlingTime;
    % depassement_x = info_x.Overshoot;
    % depassement_y = info_y.Overshoot;
    % peak_x = info_x.Peak;
    % peak_y = info_y.Peak;
    % peak_u = info_u.Peak;
    % peak_theta = info_theta.Peak;
    figure
    plot_sim(out);
    sgtitle(sprintf('LQR avec q1=%.d, q3=%.d, R=%.2f', [q1, q3 ,R]))

    % Performance_LQR = [Performance_LQR; R temps_rep_2_y temps_rep_2_x peak_y peak_x peak_theta peak_u depassement_y depassement_x];
end
%%
% T_performance_LQR = array2table(Performance_LQR, ...
%     'VariableNames', {'R', 'Temps_rep_y', 'Temps_rep_x1', ...
%     'ymax', 'x1max', 'thetamax', 'umax', ...
%     'Dep_y', 'Dep_x1'});
% 
% T_K_poles_LQR = array2table(Gain_pole_LQR, ...
%     'VariableNames', {'R', 'K1', 'K2', ...
%     'K3', 'K4', 'p_bf1', 'p_bf2', ...
%     'p_bf3', 'p_bf4'});
% 
% % Exporter vers Excel
% writetable(T_performance_LQR, 'Performance_LQR.xlsx');
% writetable(T_K_poles_LQR, 'Gains_poles_LQR.xlsx');
% 
% save("Gain_pole_LQR","Gain_pole_LQR")
% save("Performance_LQR","Performance_LQR")



%% Robustesse

% Kr = [9.0560    4.5832  -13.7344    2.9998]; %Gains choisi avec placement pole R= 4
Kr = [9.0560    4.5832  -13.7344    0.1]; % gain ajust/ pour la longueur de L en reduisant k4
M2_vec = [0.1*m2 15*m2 m2 m2 m2];
M1 = m1;
L=1;
L_vec = [L L 0.1*L 10*L L];

for i = 1:5
    M2 = M2_vec(i);
    L = L_vec(i);

    % Recalcul du modèle avec les nouveaux paramètres
        Tau = TauX;
        par_syst = [ sprintf('L=%.2fm ',L) ...
            sprintf('M1=%.2fkg M2=%.2fkg',M1,M2) ];

    % Modèle d'états du palan mobile
    A22 = (-1)/(Tau);
    A23 = (M2*g)/(M1);
    A42 = (1)/(Tau*L);
    A43 = (-g*(M1+M2))/(M1*L);
    A = [   0   1    0   0;
        0  A22  A23  0;
        0   0    0   1;
        0  A42  A43  0];
    B = [   0;
        (Kx)/(Tau);
        0;
        -(Kx)/(Tau*L)];
    C = [ 1 0 L 0];

    %Transfert vers ssystème discret avec c2d
    Tech = 0.0002; %s
    sysc = ss(A,B,C,D);
    sysd = c2d(sysc,Tech);
    F = sysd.A;
    G = sysd.B;
    C = sysd.C;
    D = sysd.D;

    % Lancer la simulation
    out = sim(model,simConfig);

    % Plots
    figure(i)
    plot_sim(out)
    sgtitle(par_syst)

end

%% generateur

for wn = [4 6 10]
    for zeta = [0.707, 0.8, 1]
        % Calcul des parametres du generateur
        k1 = 2*zeta/wn;
        k2 = 1/wn^2;
        % Fonctions de transfert continu
        H_pos = 1/(k2*s^2 + k1*s + 1);
        H_vit = s/(k2*s^2 + k1*s + 1);
        % Transformation en discret
        H_pos_d = c2d(H_pos, Tech);
        H_vit_d = c2d(H_vit, Tech);

        figure;
        step(0.5*H_pos_d,5)
        hold on;
        step(0.5*H_vit_d,5)
        legend(["x" "vitesse"])
        title(sprintf("Génération de trajectoire k1=%.2f, k2=%.2f",[k1,k2]))

        % % Simulation
        % out = sim(model_gen,simConfig);
        % t = out.Trajectoire(:,1);
        % x = out.Trajectoire(:,2);
        % v = out.Trajectoire(:,3);
        % 
        % % Affichage des courbes
        % sgtitle(sprintf('Generateur : k1 = %.4f, k2 = %.4f',k1,k2));
        % plot(t,x)
        % plot(t,v)
        % 
        % 
        % % Calcul des performances
        % info_x = stepinfo(x,t,xd_ref);
        % info_v = stepinfo(v,t,xd_ref);
        % temps_rep_3_x = info_x.SettlingTime;
        % temps_rep_3_v = info_v.SettlingTime;
        % depassement_x = info_x.Overshoot;
        % depassement_v = info_v.Overshoot;

    end
end


%% Filtre de Kalman
set_param(blk, 'sw', '1'); % bo

%constantes
c1 =10;
c2=10;
%Matrices 
Ck = [1 0 0 0; 0 0 1 0];
Lk = eye(4);
Qf = diag([0 2 0 2]); %matrice Qf de l'enonce
Rf = diag([xres^2*c1 theta_res^2*c2]);

Kf = dlqe(F,Lk,Ck,Qf,Rf);
% disp(Kf)
out = sim(model,simConfig);

%plots
t = out.ScopeData(:,1);

subplot(2,2,1);
hold on;
plot(t, out.modele(:,2));
plot(t,out.Capteurs(:,2)) % x mesure
plot(t,out.Kalman(:,2)) % x estime
hold off;
ylabel("Position (m)");
xlabel("Temps (s)");
legend(["modèle", "mesure","estimé" ])
grid on;



subplot(222);
hold on
plot(t, out.modele(:,3));
plot(t,out.Capteurs(:,3)) % mesure
plot(t,out.Kalman(:,3)) % estime
ylabel("Vitesse (m/s)");
xlabel("Temps (s)");
legend(["modèle", "mesure","estimé" ])
grid on;
hold off

subplot(223);
plot(t, out.modele(:,4));
hold on;
plot(t,out.Capteurs(:,4)) % mesure
plot(t,out.Kalman(:,4)) % estime
ylabel(" \theta (rad)");
xlabel("Temps (s)");
legend(["modèle", "mesure","estimé" ])
grid on;
hold off;

subplot(224);
hold on;
plot(t, out.modele(:,5));
plot(t,out.Capteurs(:,5)) % mesure
plot(t,out.Kalman(:,5)) % estime
ylabel("d\theta/dt(rad/s)");
xlabel("Temps (s)");
legend(["modèle", "mesure","estimé" ])
grid on;
hold off;




%% Plot résultat de simulation

function plot_sim(out)
t = out.ScopeData(:,1);
subplot(3,2,1);
plot(t, out.ScopeData(:,2));
ylabel("Commande (V)");
xlabel("Temps (s)");
grid on;


subplot(3,2,2);
plot(t, out.modele(:,2));
ylabel("Position (m)");
xlabel("Temps (s)");
grid on;



subplot(3,2,3);
plot(t, out.modele(:,3));
ylabel("Vitesse (m/s)");
xlabel("Temps (s)");
grid on;

subplot(3,2,4);
plot(t, out.modele(:,4));
ylabel(" \theta (rad)");
xlabel("Temps (s)");
grid on;

subplot(3,2,5);
plot(t, out.modele(:,5));
ylabel("d\theta/dt(rad/s)");
xlabel("Temps (s)");
grid on;

subplot(3,2,6);
plot(t, out.modele(:,6));
ylabel("y (m)");
xlabel("Temps (s)");
grid on;
end