function SyncMachineApp()
    %----------------------------------------------------------------
    % UNIVERSAL SYNCHRONOUS MACHINE ANALYZER 
    %----------------------------------------------------------------
    
    % We created the main window.
    fig = uifigure('Name', 'Universal Synchronous Machine Analyzer (PRO)', ...
                   'Position', [100, 100, 1250, 750], 'Color', 'w');
    
    % We added 3 columns for inputs, report, and graphs.
    mainGrid = uigridlayout(fig, [1, 3]);
    mainGrid.ColumnWidth = {320, 300, '1x'};
    
    
    % 1. LEFT PANEL: INPUTS
    % ----------------------------------------------------------------
    pnlInput = uipanel(mainGrid, 'Title', 'Machine Parameters & Test Data', ...
                       'FontWeight', 'bold', 'FontSize', 12, 'BackgroundColor', 'w');
    ig = uigridlayout(pnlInput, [13, 2]);
    ig.ColumnWidth = {'1x', 100};
    ig.RowHeight = num2cell(repmat(28, 1, 13));
    
    % We made functions for UI items so we do not repeat code.
    function dd = createDropdown(parent, labelText, items)
        uilabel(parent, 'Text', labelText, 'HorizontalAlignment', 'right', 'FontWeight', 'bold');
        dd = uidropdown(parent, 'Items', items);
    end
    function ef = createEditField(parent, labelText, defaultVal)
        uilabel(parent, 'Text', labelText, 'HorizontalAlignment', 'right');
        ef = uieditfield(parent, 'numeric', 'Value', defaultVal);
    end
    % We added input areas with default values.
    ddMode = createDropdown(ig, 'Operating Mode:', {'Generator', 'Motor'});
    ddConn = createDropdown(ig, 'Connection Type:', {'Star (Y)', 'Delta (Δ)'});
    
    efSn = createEditField(ig, 'Nominal Power (VA):', 100000);
    efVline = createEditField(ig, 'Line Voltage (V):', 400);
    efFreq = createEditField(ig, 'Frequency (Hz):', 50);
    efRa = createEditField(ig, 'Stator Res. (Ohms):', 0.1);
    
    efIfTest = createEditField(ig, 'Test Field Current (A):', 10);
    efVoc = createEditField(ig, 'Open Circuit V_line (V):', 400);
    efIsc = createEditField(ig, 'Short Circuit I_line (A):', 150);
    
    efPfixed = createEditField(ig, 'Fixed Losses (W):', 2000);
    efPF = createEditField(ig, 'Power Factor:', 0.8);
    ddPFType = createDropdown(ig, 'Power Factor Type:', {'Lagging', 'Leading'});
    
    % Calculation Button
    btnCalc = uibutton(ig, 'Text', 'CALCULATE & PLOT', ...
                       'FontWeight', 'bold', 'BackgroundColor', [0 0.45 0.74], 'FontColor', 'w');
    btnCalc.Layout.Row = 13;
    btnCalc.Layout.Column = [1 2];
    
    
    % 2. MIDDLE PANEL: CALCULATION REPORT
    % --------------------------------------------------------------
    pnlReport = uipanel(mainGrid, 'Title', 'Calculation Report', ...
                        'FontWeight', 'bold', 'FontSize', 12, 'BackgroundColor', 'w');
    rg = uigridlayout(pnlReport, [8, 1]); % Changed to 8 rows
    rg.RowHeight = repmat({'fit'}, 1, 8);
    
    lblStyle = {'FontSize', 13, 'FontWeight', 'bold', 'FontColor', [0.15 0.15 0.15]};
    
    lblMode = uilabel(rg, 'Text', 'Selected Mode: -', lblStyle{:});
    lblXs = uilabel(rg, 'Text', 'Sync. Reactance (Xs): -', lblStyle{:});
    lblEa = uilabel(rg, 'Text', 'Internal Voltage (Ea): -', lblStyle{:});
    lblVR = uilabel(rg, 'Text', 'Voltage Regulation: -', lblStyle{:});
    lblPcu = uilabel(rg, 'Text', 'Copper Losses (Pcu): -', lblStyle{:}); % ALT TİRE KALDIRILDI
    lblLoss = uilabel(rg, 'Text', 'Total Losses: -', lblStyle{:});
    lblEff = uilabel(rg, 'Text', 'Efficiency: -', lblStyle{:}, 'FontColor', [0 0.5 0]);
    
   
    % 3. RIGHT PANEL:PLOTS
    %-----------------------------------------------------------------
    pnlPlots = uipanel(mainGrid, 'Title', 'Visualizations', ...
                       'FontWeight', 'bold', 'FontSize', 12, 'BackgroundColor', 'w');
    pg = uigridlayout(pnlPlots, [2, 1]);
    
    axPhasor = uiaxes(pg);
    title(axPhasor, 'Phasor Diagram', 'FontWeight', 'bold');
    
    axOccScc = uiaxes(pg);
    title(axOccScc, 'OCC & SCC Characteristics', 'FontWeight', 'bold');
    
    % 4. CALCULATION AND PLOT FUNCTION 
    %----------------------------------------------------------------
    btnCalc.ButtonPushedFcn = @(btn,event) computeAndPlot();
    function computeAndPlot()
        % 1. We read the values from the interface.
        mode_val = ddMode.Value;
        conn_val = ddConn.Value;
        pf_type_val = ddPFType.Value;
        
        S_n = efSn.Value;
        V_line = efVline.Value;
        R_a = efRa.Value;
        I_f_test = efIfTest.Value;
        V_oc_line = efVoc.Value;
        I_sc_line = efIsc.Value;
        P_fixed = efPfixed.Value;
        PF = efPF.Value;
        
        % 2. We do the basic calculatıons.
        I_line = S_n / (sqrt(3) * V_line);
        if strcmp(conn_val, 'Delta (Δ)')
            V_phase = V_line;
            I_phase = I_line / sqrt(3);
            V_oc_phase = V_oc_line;
            I_sc_phase = I_sc_line / sqrt(3);
        else
            V_phase = V_line / sqrt(3);
            I_phase = I_line;
            V_oc_phase = V_oc_line / sqrt(3);
            I_sc_phase = I_sc_line;
        end
        
        Z_s = V_oc_phase / I_sc_phase;
        X_s = sqrt(max(0, Z_s^2 - R_a^2)); % To avoid negative roots.
        
        V_vec = V_phase + 0j; 
        if strcmp(pf_type_val, 'Lagging')
            theta_rad = -acos(PF); 
        else
            theta_rad = acos(PF);
        end
        
        I_vec = I_phase * exp(1j * theta_rad);
        
        if strcmp(mode_val, 'Generator')
            E_vec = V_vec + I_vec * (R_a + 1j * X_s);
        else
            E_vec = V_vec - I_vec * (R_a + 1j * X_s);
        end
        E_a = abs(E_vec);
        
        VR_percent = ((E_a - V_phase) / V_phase) * 100;
        P_active = S_n * PF;                      
        P_cu = 3 * (I_phase^2) * R_a;             
        Total_Loss = P_fixed + P_cu;              
        
        if strcmp(mode_val, 'Generator')
            Efficiency = (P_active / (P_active + Total_Loss)) * 100;
        else 
            Efficiency = ((P_active - Total_Loss) / P_active) * 100;
        end
        
        % 3. We updated the report screen.
        lblMode.Text = sprintf('Selected Mode: %s (%s)', upper(mode_val), conn_val);
        lblXs.Text   = sprintf('Sync. Reactance (Xs): %.3f Ω', X_s);
        lblEa.Text   = sprintf('Internal Voltage (Ea): %.2f V', E_a);
        lblVR.Text   = sprintf('Voltage Regulation: %.2f %%', VR_percent);
        lblPcu.Text  = sprintf('Copper Losses (Pcu): %.2f W', P_cu); % ALT TİRE KALDIRILDI
        lblLoss.Text = sprintf('Total Losses: %.2f W', Total_Loss);
        lblEff.Text  = sprintf('Efficiency: %.2f %%', Efficiency);
        
        % 4. We draw the phasor diagram in the upper place.
        cla(axPhasor); % To clear previous plot.
        hold(axPhasor, 'on'); grid(axPhasor, 'on');
        
        Drop_R = I_vec * R_a;
        Drop_X = I_vec * (1j * X_s);
        I_scale = V_phase / I_phase * 0.4; 
        I_plot = I_vec * I_scale;
        
        if strcmp(mode_val, 'Generator')
            quiver(axPhasor, 0, 0, real(V_vec), imag(V_vec), 0, 'k', 'LineWidth', 2, 'MaxHeadSize', 0.05);
            quiver(axPhasor, real(V_vec), imag(V_vec), real(Drop_R), imag(Drop_R), 0, 'g', 'LineWidth', 2, 'MaxHeadSize', 0.1);
            quiver(axPhasor, real(V_vec + Drop_R), imag(V_vec + Drop_R), real(Drop_X), imag(Drop_X), 0, 'm', 'LineWidth', 2, 'MaxHeadSize', 0.1);
            quiver(axPhasor, 0, 0, real(E_vec), imag(E_vec), 0, 'r', 'LineWidth', 2, 'MaxHeadSize', 0.05);
        else
            quiver(axPhasor, 0, 0, real(E_vec), imag(E_vec), 0, 'r', 'LineWidth', 2, 'MaxHeadSize', 0.05);
            quiver(axPhasor, real(E_vec), imag(E_vec), real(Drop_R), imag(Drop_R), 0, 'g', 'LineWidth', 2, 'MaxHeadSize', 0.1);
            quiver(axPhasor, real(E_vec + Drop_R), imag(E_vec + Drop_R), real(Drop_X), imag(Drop_X), 0, 'm', 'LineWidth', 2, 'MaxHeadSize', 0.1);
            quiver(axPhasor, 0, 0, real(V_vec), imag(V_vec), 0, 'k', 'LineWidth', 2, 'MaxHeadSize', 0.05);
        end
        quiver(axPhasor, 0, 0, real(I_plot), imag(I_plot), 0, 'b', 'LineWidth', 1.5, 'LineStyle', '-.', 'MaxHeadSize', 0.05);
        
        axis(axPhasor, 'equal');
        all_X = [0, real(V_vec), real(E_vec), real(I_plot)];
        all_Y = [0, imag(V_vec), imag(E_vec), imag(I_plot)];
        pad_X = (max(all_X) - min(all_X)) * 0.15;
        pad_Y = (max(all_Y) - min(all_Y)) * 0.15;
        if pad_Y == 0, pad_Y = 20; end
        xlim(axPhasor, [min(all_X)-pad_X, max(all_X)+pad_X]);
        ylim(axPhasor, [min(all_Y)-pad_Y, max(all_Y)+pad_Y]);
        xlabel(axPhasor, 'Real Axis (Volts)');
        ylabel(axPhasor, 'Imaginary Axis (Volts)');
        hold(axPhasor, 'off');
        
        if strcmp(mode_val, 'Generator')
            legend(axPhasor, 'Terminal Voltage (V)', 'Resistive Drop (I*Ra)', 'Reactive Drop (jI*Xs)', ...
                   'Internal Voltage (E_a)', 'Current (I)', 'Location', 'best');
        else
            legend(axPhasor, 'Internal Voltage (E_a)', 'Resistive Drop (I*Ra)', 'Reactive Drop (jI*Xs)', ...
                   'Terminal Voltage (V)', 'Current (I)', 'Location', 'best');
        end
        % 5. We draw the OCC & SCC graphs in the below place.
        cla(axOccScc, 'reset'); 
        grid(axOccScc, 'on'); hold(axOccScc, 'on');
        
        If_range = linspace(0, I_f_test * 2, 100); 
        Isc_curve = (I_sc_line / I_f_test) * If_range; 
        sat_factor = 1.2; 
        Voc_curve = V_oc_line * (tanh((If_range / I_f_test) * sat_factor) / tanh(sat_factor));
        initial_slope = (V_oc_line / I_f_test) * (sat_factor / tanh(sat_factor));
        AGL_curve = initial_slope * If_range;
        
        % Left axis is for Voltage 
        yyaxis(axOccScc, 'left');
        plot(axOccScc, If_range, Voc_curve, 'b', 'LineWidth', 2); 
        plot(axOccScc, If_range, AGL_curve, 'b--', 'LineWidth', 1.5); 
        plot(axOccScc, I_f_test, V_oc_line, 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r'); 
        ylabel(axOccScc, 'Line Voltage (Volts)', 'FontWeight', 'bold');
        ylim(axOccScc, [0, max(AGL_curve(1:70))]); 
        axOccScc.YColor = 'b';
        
        % Right axis for Current
        yyaxis(axOccScc, 'right');
        plot(axOccScc, If_range, Isc_curve, 'g', 'LineWidth', 2);
        plot(axOccScc, I_f_test, I_sc_line, 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r');
        ylabel(axOccScc, 'Short Circuit Current (Amps)', 'FontWeight', 'bold');
        ylim(axOccScc, [0, max(Isc_curve)*1.1]);
        axOccScc.YColor = [0 0.5 0];
        
        xlabel(axOccScc, 'Field Current (I_f) [Amps]', 'FontWeight', 'bold');
        legend(axOccScc, 'OCC (Saturation)', 'Air Gap Line (AGL)', 'Test Point', 'SCC (Linear)', 'Location', 'northwest');
        hold(axOccScc, 'off');
    end
    % We run the functions once to draw graphs when app opens.
    computeAndPlot();
end