from flask import Flask, render_template
import csv
import os

app = Flask(__name__)
CSV_FILE = "monitoring_history.csv"

def read_monitoring_data():
    data = []
    if os.path.exists(CSV_FILE):
        with open(CSV_FILE, newline='') as f:
            reader = csv.DictReader(f)
            for row in reader:
                data.append(row)
    return data

@app.route("/")
def index():
    history = read_monitoring_data()
    return render_template("dashboard.html", history=history)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
