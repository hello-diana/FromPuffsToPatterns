# 2024/09/02 16:06:31
# start time
# https://api.hexoskin.com/docs/resource/datatype/

"""
Heart rate: Average over the last 16 heart beats.
Frequency: 1 Hz
Source data: RR_interval_quality and RR_interval which are based on ecg
Method of calculation:
On a QRS detection, if the ECG_STATUS_UNRELIABLE_RR is set to off, the HR is put in the 32 HR buffer. Then the HR is calculated as the average on the last 16 HR.
On initialisation HR is set to 70 BPM.
Quality score: heart_rate_quality
Average: last 16 beats
Valid range: 30 to 220 BPM.
Range is defined by the limits fixed on RR_interval_quality
Value on initialisation: 70 BPM
Behavior on invalid detection: keep value of last valid HR
Unit: BPM 
"""

import numpy as np
import matplotlib.pyplot as plt
import pandas as pd
from scipy.io import wavfile
from datetime import datetime, timedelta
import sqlite3

# Load the .wav file
file_path = '/Users/yiyangwang/Documents/PhD/PuffPacket Cont./Pilot study/Hexoskin - participant 00/record_295691/heart_rate.wav'
sampling_rate, data = wavfile.read(file_path)
# sampling_rate: 1 Hz

# Check if data is stereo or mono
if len(data.shape) > 1:
    data = data[:, 0]  # Take the first channel if stereo

# Define the start time for the heart rate signal
wav_start_time = datetime(2024, 9, 2, 16, 6, 31).timestamp() * 1000  # 2024/09/02 16:06:31 in milliseconds

# Generate time axis in seconds
time_axis = np.linspace(wav_start_time, wav_start_time + (len(data) / sampling_rate) * 1000, num=len(data), endpoint=False)

# Load the puffing event data from the database
db_file_path = '/Users/yiyangwang/Documents/PhD/PuffPacket Cont./Pilot study/Data Processing/dataProcessing/database/mobile_0.db'
conn = sqlite3.connect(db_file_path)
puff_data = pd.read_sql("SELECT * FROM puff_table_0;", conn)

# # Convert the puff timestamps (in milliseconds) to human-readable datetime format
# puff_data['timestamp_converted'] = pd.to_datetime(puff_data['timestamp'], unit='ms')

# Function to calculate the seconds relative to the wav start time
# def seconds_relative_to_wav(puff_time):
#     return (puff_time - wav_start_time).total_seconds()

# Get the time windows (5 minutes before and after) for each puff event in seconds relative to the wav start time
time_windows = []
for puff_time in puff_data['timestamp']:
    start_window = puff_time - 2 * 60 * 1000  # 2 minutes before
    end_window = puff_time + 2 * 60 * 1000  # 2 minutes after
    time_windows.append((start_window, end_window))

# Let's map these timestamps to the heart rate data time axis and extract the corresponding segments
time_window_mapping = pd.DataFrame(time_windows, columns=['Start_Seconds', 'End_Seconds'])
time_window_mapping['Puff_Timestamp'] = puff_data['timestamp']

# Define the number of subplots per figure
subplots_per_figure = 5
num_events = len(time_windows)
num_figures = (num_events + subplots_per_figure - 1) // subplots_per_figure  # Calculate how many figures are needed

# Plot the heart rate for 2 minutes before and after each puffing event
for fig_num in range(num_figures):
    plt.figure(figsize=(10, 20))  # Create a new figure for each set of 5 subplots
    
    for i in range(subplots_per_figure):
        event_index = fig_num * subplots_per_figure + i
        if event_index >= num_events:
            break  # Stop if we've plotted all events
        
        start, end = time_windows[event_index]
        print("start:", start, "end:", end)
        puff_time_in_seconds = puff_data['timestamp'].iloc[event_index]
        print("puff_time_in_seconds:", puff_time_in_seconds)
        
        # Find the data in the time axis corresponding to the 2 minutes before and after the puff event
        before_indices = np.where((time_axis >= start) & (time_axis < puff_time_in_seconds))
        after_indices = np.where((time_axis > puff_time_in_seconds) & (time_axis <= end))
        
        # Extract the corresponding heart rate data
        hr_data_before = data[before_indices]
        hr_data_after = data[after_indices]
        
        time_segment_before = time_axis[before_indices]
        print("time_segment_before:", time_segment_before[0])
        print(pd.to_datetime(time_segment_before[0], unit='ms'))
        # Convert the time segment to human-readable datetime format
        time_segment_before_readable = [pd.to_datetime(timestamp, unit='ms') for timestamp in time_segment_before]
        print("time_segment_before_readable:", time_segment_before_readable)
        time_segment_after = time_axis[after_indices]
        time_segment_after_readable = [pd.to_datetime(timestamp, unit='ms') for timestamp in time_segment_after]
        
        # Calculate the mean heart rate for the 2 minutes before and after the puffing event
        mean_hr_before = np.mean(hr_data_before)
        mean_hr_after = np.mean(hr_data_after)
        
        # Create a subplot for each puffing event
        plt.subplot(subplots_per_figure, 1, i+1)
        
        # Plot heart rate before the puff event
        plt.plot(time_segment_before_readable, hr_data_before, label=f'Heart Rate Before Event {event_index + 1}', color='blue')
        
        # Plot heart rate after the puff event
        plt.plot(time_segment_after_readable, hr_data_after, label=f'Heart Rate After Event {event_index + 1}', color='orange')
        
        # Mark the puff event with a red dashed line
        plt.axvline(puff_time_in_seconds, color='r', linestyle='--', label='Puff Event')
        
        # Plot the mean heart rate before and after the puff event
        plt.axhline(mean_hr_before, color='green', linestyle='--', label=f'Mean HR Before: {mean_hr_before:.2f}')
        plt.axhline(mean_hr_after, color='purple', linestyle='--', label=f'Mean HR After: {mean_hr_after:.2f}')
        
        plt.xlabel('Timestamp (milliseconds)')
        plt.ylabel('Amplitude')
        plt.legend()

    # plt.tight_layout()
    plt.show()