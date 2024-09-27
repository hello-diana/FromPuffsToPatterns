import sqlite3
import pandas as pd

# Path to the SQLite database
db_path = '/Users/yiyangwang/Documents/PhD/PuffPacket Cont./Data Processing/dataProcessing/database/mobile_0.db'  # Replace with your database path

# Connect to the SQLite database
conn = sqlite3.connect(db_path)
cursor = conn.cursor()

# Query to get puff timestamps from 'puff_table_0'
cursor.execute("SELECT timestamp FROM puff_table_0;")
puff_timestamps = [row[0] for row in cursor.fetchall()]

# Define a small time window around each puff timestamp to find nearby location data
time_window = 1000  # milliseconds

# Query to find location data within a small time window around each puff timestamp
location_data_nearby = []
for puff_time in puff_timestamps:
    cursor.execute("""
        SELECT latitude, longitude, timestamp
        FROM motion_table_0
        WHERE timestamp BETWEEN ? AND ?
    """, (puff_time - time_window, puff_time + time_window))
    location_data_nearby.extend(cursor.fetchall())

# Close the database connection
conn.close()

# Convert the extracted data to a DataFrame
location_df_nearby = pd.DataFrame(location_data_nearby, columns=['latitude', 'longitude', 'timestamp'])

# Display the DataFrame (optional, for checking)
print(location_df_nearby)

import matplotlib.pyplot as plt
import folium
import pandas as pd

# Assuming `location_df_nearby` is your DataFrame containing latitude, longitude, and timestamp

# Center of the map based on the average of latitudes and longitudes
center_lat = location_df_nearby['latitude'].mean()
center_lon = location_df_nearby['longitude'].mean()

# Create a folium map centered around the average location
puff_map = folium.Map(location=[center_lat, center_lon], zoom_start=15)

# Add each puff location to the map
for _, row in location_df_nearby.iterrows():
    folium.Marker([row['latitude'], row['longitude']], popup=f"Timestamp: {row['timestamp']}").add_to(puff_map)

# Save the map to an HTML file
map_file_path = 'puff_locations_map.html'
puff_map.save(map_file_path)