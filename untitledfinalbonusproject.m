clear all;
close all;
%email: rezz.002t@gmail.com
%password: qisw waiw wxul jyvi
% Initialize Arduino and CO2 sensor
a = arduino('COM4', 'Nano3', 'Libraries', {'I2C'});

% Initialize the button connected to D6
buttonPin = 'D6';
configurePin(a, buttonPin, 'DigitalInput');

% Initialize SGP30 sensor
sgp30obj = sgp30(a);

disp('Warming up the sensor... reading 40 times. Do not use these values.');
for i = 1:40
    pause(0.4);
    warmup = readEquivalentCarbondioxide(sgp30obj);
end
disp('Sensor warmed up. Starting continuous measurement...');

% Prepare for live plotting
figure;
hold on;
title('Real-Time eCO2 Readings');
xlabel('Sample Number');
ylabel('eCO2 (ppm)');
grid on;

% Initialize data storage
data = [];
sampleNum = 0;

% Define parameters for Morse code
buzzerPin = 'D5'; % Define the buzzer pin
dotDuration = 0.4;   % Duration of a dot (seconds)
dashDuration = 0.6;  % Duration of a dash (seconds)
letterGap = 0.6;     % Gap between letters (seconds)
wordGap = 1.4;       % Gap between words (seconds)
frequency = 1000;    % Tone frequency (Hz)

% Define Morse code for "CO2"
morse_CO2 = {
    'C', [2 1 2 1];    % C: -.-. (dash, dot, dash, dot)
    'O', [2 2 2];      % O: --- (dash, dash, dash)
    '2', [1 1 2 2 2]   % 2: ..--- (dot, dot, dash, dash, dash)
};

% Prompt the user for email credentials
prompt = 'Enter your email: ';
mail = input(prompt, 's');
prompt = 'Enter your email password: ';
password = input(prompt, 's');

% Define the SMTP server and port
smtpServer = 'smtp.gmail.com';
port = '465';

% Set preferences for email
setpref('Internet', 'SMTP_Server', smtpServer);
setpref('Internet', 'E_mail', mail);
setpref('Internet', 'SMTP_Username', mail);
setpref('Internet', 'SMTP_Password', password);

% Configure Java mail properties
props = java.lang.System.getProperties;
props.setProperty('mail.smtp.auth', 'true');
props.setProperty('mail.smtp.socketFactory.class', 'javax.net.ssl.SSLSocketFactory');
props.setProperty('mail.smtp.socketFactory.port', port);

% Variables to track time above threshold
timeAboveThreshold1 = 0;
timeAboveThreshold2 = 0;
timeAboveThreshold3 = 0;
threshold1 = 500;    % ppm (for first Morse code)
threshold2 = 1500;    % ppm (for second Morse code and email)
threshold3 = 2600;    % ppm (for email and continuous Morse code)
warningDuration = 5;  % seconds
morsePlayed1 = false; % Flag for first Morse code (1000 ppm)
morsePlayed2 = false; % Flag for second Morse code and email (2000 ppm)
morsePlayed3 = false; % Flag for third Morse code (2600 ppm)

try
    % Continuous sampling loop
    while true
        % Check if button is pressed
        buttonState = readDigitalPin(a, buttonPin);
        
        if buttonState == 1
            % If the button is pressed, stop the loop
            disp('Button pressed. Stopping measurement...');
            break;
        end
        
        % Regular sampling
        pause(0.3); 
        sampleNum = sampleNum + 1;
        co2Value = readEquivalentCarbondioxide(sgp30obj);
        data(end+1) = co2Value;  
        
        % Update plot
        plot(data, '-b');
        drawnow;
        
        % Display current value in Command Window
        fprintf('Sample %d: eCO2 = %d ppm\n', sampleNum, co2Value);
        
        % Step 1: If CO2 level is above or equal to 1000 ppm, increment the timer
        if co2Value >= threshold1
            timeAboveThreshold1 = timeAboveThreshold1 + 0.3; % Increment by the sampling rate (0.3 sec)
            
            % If CO2 has been above 1000 ppm for 5 seconds and the first Morse code hasn't been played
            if timeAboveThreshold1 >= warningDuration && ~morsePlayed1
                disp('CO2 level above 1000 ppm for 5 seconds! Playing first Morse code...');
                
                % Play Morse code for "CO2"
                morseSequence = {'C', 'O', '2'}; % The sequence of characters
                for i = 1:length(morseSequence)
                    charCode = morseSequence{i};
                    % Find the pattern for the current character
                    codePattern = morse_CO2{strcmp(morse_CO2(:, 1), charCode), 2};
                    
                    % Play the character's Morse code pattern
                    for j = 1:length(codePattern)
                        if codePattern(j) == 1
                            playTone(a, buzzerPin, frequency, dotDuration); % Play dot
                        elseif codePattern(j) == 2
                            playTone(a, buzzerPin, frequency, dashDuration); % Play dash
                        end
                        pause(dotDuration); % Gap between parts of a character
                    end
                    
                    % Pause for letter gap if not the last character
                    if i < length(morseSequence)
                        pause(letterGap);
                    end
                end
                
                % Pause for word gap before repeating
                pause(wordGap);
                
                % Set the flag to prevent multiple plays for this threshold
                morsePlayed1 = true;
            end
        else
            % Reset the timer if CO2 level is below threshold
            timeAboveThreshold1 = 0;
        end
        
        % Step 2: If CO2 level reaches or exceeds 2000 ppm
        if co2Value >= threshold2 && ~morsePlayed2
            disp('CO2 level above 1500 ppm! Playing second Morse code and sending email...');
            
            % Play Morse code for "CO2"
            morseSequence = {'C', 'O', '2'}; % The sequence of characters
            for i = 1:length(morseSequence)
                charCode = morseSequence{i};
                % Find the pattern for the current character
                codePattern = morse_CO2{strcmp(morse_CO2(:, 1), charCode), 2};
                
                % Play the character's Morse code pattern
                for j = 1:length(codePattern)
                    if codePattern(j) == 1
                        playTone(a, buzzerPin, frequency, dotDuration); % Play dot
                    elseif codePattern(j) == 2
                        playTone(a, buzzerPin, frequency, dashDuration); % Play dash
                    end
                    pause(dotDuration); % Gap between parts of a character
                end
                
                % Pause for letter gap if not the last character
                if i < length(morseSequence)
                    pause(letterGap);
                end
            end
            
            % Pause for word gap before repeating
            pause(wordGap);
            
            % Send email
            sendmail(mail, 'CO2 detected', 'Hello, CO2 level is more than 1500ppm!');
            
            % Set flags to prevent repeated actions
            morsePlayed2 = true;
        end
        
        % Step 3: If CO2 level reaches or exceeds 2600 ppm
        if co2Value >= threshold3 && ~morsePlayed3
            disp('CO2 level above 2600 ppm! Sending email and starting continuous Morse code...');
            
            % Send email with warning message
            sendmail(mail, 'Leave the area IMMEDIATELY', 'Hello, CO2 level is more than 2600ppm. Immediately leave the place!');
            
            % Start continuous Morse code on Arduino and laptop
            morseSequence = {'C', 'O', '2'}; % The sequence of characters
            while true
                % Check if the button is pressed to stop Morse code
                buttonState = readDigitalPin(a, buttonPin);
                if buttonState == 1
                    disp('Button pressed. Stopping continuous Morse code.');
                    break;
                end
                
                % Play Morse code for "CO2" continuously
                for i = 1:length(morseSequence)
                    charCode = morseSequence{i};
                    % Find the pattern for the current character
                    codePattern = morse_CO2{strcmp(morse_CO2(:, 1), charCode), 2};
                    
                    % Play the character's Morse code pattern
                    for j = 1:length(codePattern)
                        if codePattern(j) == 1
                            playTone(a, buzzerPin, frequency, dotDuration); % Play dot
                        elseif codePattern(j) == 2
                            playTone(a, buzzerPin, frequency, dashDuration); % Play dash
                        end
                        pause(dotDuration); % Gap between parts of a character
                    end
                    
                    % Pause for letter gap if not the last character
                    if i < length(morseSequence)
                        pause(letterGap);
                    end
                end 
            end 
        end 
    end 
end 