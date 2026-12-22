"""3D viewer for raw c3d trial files"""


import sys
import os
import csv
import numpy as np
import ezc3d
from PyQt5.QtWidgets import (QApplication, QMainWindow, QWidget, QVBoxLayout, 
                             QHBoxLayout, QLabel, QComboBox, QPushButton, 
                             QSlider)
from PyQt5.QtCore import Qt, QTimer, QEvent
import pyvistaqt
import pyvista as pv


## Setup markers and model
# Define marker list that are to be imported
BIKE_MARKERS  = {"HM", "HL", "HR", "BL", "BR", "Back", "Seat", "Front"} # bike markers

ALLOWED_MARKERS = BIKE_MARKERS | {"LFHD", "RFHD", "LBHD", "RBHD",       # head
                                "C7", "T10", "CLAV", "STRN", "RBAK",    # spine/chest
                                "LSHO", "LUPA", "LELB", "LFRM", "LWRA", "LWRB", "LFIN", # shoulders/arms
                                "RSHO", "RUPA", "RELB", "RFRM", "RWRA", "RWRB", "RFIN",
                                "LASI", "RASI", "LPSI", "RPSI", "LC", "RC",     # pelvis
                                "LTHI", "LKNE", "LTIB", "LANK", "LHEE", "LTOE", # legs
                                "RTHI", "RKNE", "RTIB", "RANK", "RHEE", "RTOE"}


# Define segments and their marker connections
BIKE_FRAME_SEG = [("HM", "BL"), ("HM", "BR"), ("BL", "Back"), ("BR", "Back"),
                  ("BL", "BR"), ("HM", "Seat"), ("Back", "Seat")]
HANDLEBAR_SEG  = [("HL", "HM"), ("HM", "HR")]
HEAD_SEG       = [("LFHD", "RFHD"), ("LFHD", "LBHD"), ("RFHD", "RBHD"), ("LBHD", "RBHD")]
TORSO_SEG      = [("C7", "T10"), ("C7", "CLAV"), ("CLAV", "STRN")]
SHOULDER_SEG   = [("LSHO", "RSHO"), ("CLAV", "LSHO"), ("CLAV", "RSHO")]
L_ARM_SEG      = [("LSHO", "LELB"), ("LELB", "LWRA"), ("LELB", "LWRB"), ("LWRA", "LFIN"), ("LWRB", "LFIN")]
R_ARM_SEG      = [("RSHO", "RELB"), ("RELB", "RWRA"), ("RELB", "RWRB"), ("RWRA", "RFIN"), ("RWRB", "RFIN")]
PELVIS_SEG     = [("LASI", "RASI"), ("LPSI", "RPSI"), ("LASI", "LPSI"), ("RASI", "RPSI")]
L_LEG_SEG      = [("LASI", "LKNE"), ("LKNE", "LANK"), ("LANK", "LHEE"), ("LANK", "LTOE")]
R_LEG_SEG      = [("RASI", "RKNE"), ("RKNE", "RANK"), ("RANK", "RHEE"), ("RANK", "RTOE")]

# Define: (segment, color, line_width)
SEGMENT_GROUPS = [(BIKE_FRAME_SEG, (0.2, 0.4, 0.8), 5), # blue
                  (HANDLEBAR_SEG, (0.8, 0.2, 0.2), 5),  # red
                  (HEAD_SEG, (0.9, 0.7, 0.1), 2),       # yellow
                  (TORSO_SEG, (0.7, 0.7, 0.7), 2),      # grey
                  (SHOULDER_SEG, (0.6, 0.3, 0.7), 2),   # purple
                  (L_ARM_SEG, (0.2, 0.75, 0.4), 2),     # bright green
                  (R_ARM_SEG, (0.1, 0.55, 0.3), 2),     # dark green
                  (PELVIS_SEG, (0.8, 0.5, 0.2), 2),     # orange
                  (L_LEG_SEG, (0.3, 0.6, 0.9), 2),      # bright blue
                  (R_LEG_SEG, (0.1, 0.4, 0.75), 2)]     # dark blue


## Load marker data and sampling frequency from c3d file
def load_c3d(path):
    c3d_file = ezc3d.c3d(path)
    fs       = int(c3d_file["parameters"]["POINT"]["RATE"]["value"][0])
    marker_names = c3d_file["parameters"]["POINT"]["LABELS"]["value"]
    marker_data  = c3d_file["data"]["points"] # ( 4 with (X, Y, Z, 1), N_markers, N_frames)

    markers = {}
    for i, name in enumerate(marker_names):
        name = name.strip()
        if name not in ALLOWED_MARKERS:
            continue
        markers[name] = marker_data[:3, i, :].T.astype(np.float64)

    return markers, fs


## Get subjects and trials
def find_subject_folders(root):
    subject_folders = [e for e in os.listdir(root) if os.path.isdir(os.path.join(root, e))]
    
    return sorted(subject_folders, key=get_subject_number)

# Sort subject by numbers in the folder name "WI_S1" -> 1
def get_subject_number(subject_folder):
    return int(subject_folder.split("S")[-1])

# Loads master trial list with {{s}} as subject placeholder
def load_trial_list(root):
    csv_path = os.path.join(os.path.dirname(os.path.dirname(root)), 
                            "master", os.path.basename(root), "trials.csv")
    
    if not os.path.isfile(csv_path):
        print(f"Master trial list not found at {csv_path}, using raw filenames.")
        return []
    
    rows = []
    with open(csv_path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            rows.append({"c3d_filename": row["c3d_filename"].strip(),
                         "identifier":   row["identifier"].strip(),})
    return rows

# Map trial identifiers to c3d filenames for subject
def find_trials(root, subject, trial_list):
    subject_num = str(get_subject_number(subject))

    if trial_list:
        id_to_c3d = {}
        for row in trial_list:
            c3d_name = row["c3d_filename"].replace("{{s}}", subject_num)
            trial_id = row["identifier"].replace("{{s}}", subject_num)
            id_to_c3d[trial_id] = c3d_name

        return id_to_c3d
    else:
        # when master trial list is non-existent
        folder = os.path.join(root, subject)
        files  = sorted(f for f in os.listdir(folder) if f.endswith(".c3d"))
        c3d_names = [os.path.splitext(f)[0] for f in files]
        
        return {s: s for s in c3d_names}



## Handle the real-time 3D rendering for markers and segments with PyVista
class TrialRenderer:
    def __init__(self, plotter):
        self.pl             = plotter
        self.segment_actors = []
        self.marker_actors  = {}
        self.markers        = {}
        self.initialized    = False

    # load a new trial
    def setup(self, markers, floor_z):
        self.pl.clear()
        self.segment_actors = []
        self.marker_actors  = {}
        self.markers        = markers

        # create floor
        grid = pv.Plane(center=(0, 0, floor_z),
                        direction=(0, 0, 1),
                        i_size=6000, j_size=6000,
                        i_resolution=20, j_resolution=20)
        self.pl.add_mesh(grid, color=(0.15, 0.15, 0.15), opacity=0.6,
                         show_edges=True, edge_color=(0.3, 0.3, 0.3),
                         line_width=0.5, render=False)

        # create segment lines
        for segment, color, line_width in SEGMENT_GROUPS:
            points, connections = self.make_segment_lines(segment, frame=0)
            if points is None:
                continue
            poly = pv.PolyData()
            poly.points = points
            poly.lines  = connections
            self.pl.add_mesh(poly, color=color, line_width=line_width,
                             render_lines_as_tubes=True, render=False)
            self.segment_actors.append((poly, segment))

        # create marker Kugeln
        for name in markers:
            is_bike  = name in BIKE_MARKERS
            if is_bike:
                radius = 16
                color  = (0.25, 0.45, 0.85)
            else:
                radius = 9
                color  = (0.65, 0.65, 0.65)
            sphere   = pv.Sphere(radius=radius, center=(0, 0, 0),
                                 theta_resolution=10, phi_resolution=10)
            actor   = self.pl.add_mesh(sphere, color=color, render=False)
            self.marker_actors[name] = actor

        self.initialized = True

    # update scene for one frame
    def update(self, frame):
        if not self.initialized:
            return

        # update segment lines
        for poly, segment in self.segment_actors:
            points, connections = self.make_segment_lines(segment, frame)
            if points is not None:
                poly.points = points
                poly.lines  = connections
                poly.Modified()

        # update marker positions
        for name, actor in self.marker_actors.items():
            position = self.markers[name][frame]
            if np.any(np.isnan(position)):
                actor.SetVisibility(False)
            else:
                actor.SetVisibility(True)
                actor.SetPosition(position)
                
        self.pl.render()
        
    # Make connections for a segment
    def make_segment_lines(self, segment, frame):
        points      = []
        connections = []
        idx         = 0
        for m1, m2 in segment:
            if m1 not in self.markers or m2 not in self.markers:
                continue
            p1 = self.markers[m1][frame]
            p2 = self.markers[m2][frame]
            if np.any(np.isnan(p1)) or np.any(np.isnan(p2)):
                continue
            points.extend([p1, p2])
            connections.extend([2, idx, idx + 1])
            idx += 2
        if not points:
            return None, None
        return np.array(points, dtype=np.float64), np.array(connections, dtype=np.int_)


## GUI window for selecting and playing trials
class MainWindow(QMainWindow):
    def __init__(self, root):
        super().__init__()
        self.root     = root
        self.markers  = {}
        self.fs       = 250
        self.n_frames = 0
        self.frame    = 0
        self.playing  = False

        self.subjects   = find_subject_folders(root)
        self.trial_list = load_trial_list(root)
        self.id_to_c3d  = {}

        self.setWindowTitle("Trial Viewer")
        self.resize(1400, 900)
        self.create_ui()

        # load trials for first subject
        self.change_subject(self.subjects[0])

        # play trial timer (updates at 60 fps but matches the 250 frames to play in real time)
        self.timer = QTimer()
        self.timer.setInterval(16)
        self.timer.timeout.connect(self.next_frame)
        self.frame_accumulator = 0.0
        self.play_speed        = 1.0

    # create GUI widgets and layout
    def create_ui(self):
        central = QWidget()
        self.setCentralWidget(central)
        root_layout = QVBoxLayout(central)
        root_layout.setContentsMargins(6, 6, 6, 4)
        root_layout.setSpacing(4)

        # top bar
        top_bar = QHBoxLayout()
        top_bar.setSpacing(10)

        top_bar.addWidget(QLabel("Subject:"))
        self.subject_box = QComboBox()
        self.subject_box.addItems(self.subjects)
        self.subject_box.setFixedWidth(100)
        self.subject_box.currentTextChanged.connect(self.change_subject)
        top_bar.addWidget(self.subject_box)

        top_bar.addWidget(QLabel("Trial:"))
        self.trial_box = QComboBox()
        self.trial_box.setFixedWidth(400)
        top_bar.addWidget(self.trial_box)

        prev_button = QPushButton("◀")
        prev_button.setFixedWidth(34)
        prev_button.setToolTip("Previous trial")
        prev_button.clicked.connect(self.previous_trial)
        top_bar.addWidget(prev_button)

        next_button = QPushButton("▶")
        next_button.setFixedWidth(34)
        next_button.setToolTip("Next trial")
        next_button.clicked.connect(self.next_trial)
        top_bar.addWidget(next_button)

        open_button = QPushButton("Open")
        open_button.setFixedWidth(80)
        open_button.clicked.connect(self.open_trial)
        top_bar.addWidget(open_button)
        top_bar.addStretch()
        root_layout.addLayout(top_bar)

        # 3D PyVista viewport
        self.plotter = pyvistaqt.QtInteractor(self)
        self.plotter.set_background("black")
        self.plotter.installEventFilter(self)
        root_layout.addWidget(self.plotter, stretch=1)

        self.renderer = TrialRenderer(self.plotter)

        # bottom bar
        bottom_bar = QHBoxLayout()
        bottom_bar.setSpacing(8)

        self.play_button = QPushButton("▶  Play")
        self.play_button.setFixedWidth(90)
        self.play_button.clicked.connect(self.toggle_play)
        bottom_bar.addWidget(self.play_button)

        self.slider = QSlider(Qt.Horizontal)
        self.slider.setMaximum(0)
        self.slider.valueChanged.connect(self.set_frame)
        bottom_bar.addWidget(self.slider)

        self.frame_label = QLabel("-")
        self.frame_label.setFixedWidth(200)
        bottom_bar.addWidget(self.frame_label)

        root_layout.addLayout(bottom_bar)

    # subject and trial selection
    def change_subject(self, subject):
        self.trial_box.clear()
        self.id_to_c3d = find_trials(self.root, subject, self.trial_list)
        self.trial_box.addItems(self.id_to_c3d.keys())

    def previous_trial(self):
        index = self.trial_box.currentIndex()
        if index > 0:
            self.trial_box.setCurrentIndex(index - 1)
            self.open_trial()

    def next_trial(self):
        index = self.trial_box.currentIndex()
        if index < self.trial_box.count() - 1:
            self.trial_box.setCurrentIndex(index + 1)
            self.open_trial()

    def open_trial(self):
        subject      = self.subject_box.currentText()
        display_name = self.trial_box.currentText()
        if not display_name:
            return
        c3d_name = self.id_to_c3d.get(display_name, display_name)
        path     = os.path.join(self.root, subject, c3d_name + ".c3d")
        print(f"Loading {path}...")

        self.markers, self.fs = load_c3d(path)
        self.n_frames = next(iter(self.markers.values())).shape[0]
        self.frame    = 0

        # place floor slightly below lowest markers
        all_points = np.concatenate(list(self.markers.values()), axis=0)
        floor_z    = float(np.nanpercentile(all_points[:, 2], 1)) - 50
        self.renderer.setup(self.markers, floor_z)

        # side-view camera from +X looking at scene center
        centroid = np.nanmean(all_points, axis=0)
        extent   = np.nanpercentile(all_points, 99, axis=0) - np.nanpercentile(all_points, 1, axis=0)
        distance = float(np.max(extent)) * 1.8

        self.plotter.camera.focal_point = centroid.tolist()
        self.plotter.camera.position    = (centroid[0] + distance,
                                           centroid[1],
                                           centroid[2] + distance * 0.25)
        self.plotter.camera.up = (0, 0, 1)

        self.slider.blockSignals(True)
        self.slider.setMaximum(self.n_frames - 1)
        self.slider.setValue(0)
        self.slider.blockSignals(False)

        self.setWindowTitle(f"{subject} - {display_name}")
        self.draw()
        self.plotter.setFocus()

    # playback controls
    def toggle_play(self):
        if not self.markers:
            return
        if not self.playing and self.frame >= self.n_frames - 1:
            self.frame = 0
            self.slider.blockSignals(True)
            self.slider.setValue(0)
            self.slider.blockSignals(False)
        self.playing = not self.playing
        self.play_button.setText("⏸  Pause" if self.playing else "▶  Play")
        self.play_speed        = 1.0
        self.frame_accumulator = 0.0
        if self.playing:
            self.timer.start()
        else:
            self.timer.stop()

    def next_frame(self):
        self.frame_accumulator += self.play_speed * self.fs / 60.0
        steps = int(self.frame_accumulator)
        if steps == 0:
            return
        self.frame_accumulator -= steps
        new_frame = self.frame + steps
        if new_frame >= self.n_frames or new_frame < 0:
            new_frame = max(0, min(new_frame, self.n_frames - 1))
            self.timer.stop()
            self.playing = False
            self.play_button.setText("▶  Play")
        self.frame = new_frame
        self.slider.blockSignals(True)
        self.slider.setValue(self.frame)
        self.slider.blockSignals(False)
        self.draw()

    # slider and frame update
    def set_frame(self, value):
        self.frame = value
        self.draw()

    def draw(self):
        if not self.markers:
            return
        seconds = self.frame / self.fs
        self.frame_label.setText(f"frame  {self.frame + 1:>5} / {self.n_frames}    {seconds:6.3f} s")
        self.renderer.update(self.frame)

    # intercept key events before the VTK widget consumes them
    def eventFilter(self, obj, event):
        if event.type() == QEvent.KeyPress:
            self.keyPressEvent(event)
            return True
        if event.type() == QEvent.KeyRelease:
            self.keyReleaseEvent(event)
            return True
        return super().eventFilter(obj, event)

    # keyboard shortcuts
    def keyPressEvent(self, event):
        if event.isAutoRepeat():
            return
        key     = event.key()
        is_cmd  = bool(event.modifiers() & Qt.ControlModifier)

        if key in (Qt.Key_Space, Qt.Key_Return):
            self.toggle_play()
        elif key == Qt.Key_Right and not is_cmd:
            self.slider.setValue(min(self.frame + 1, self.n_frames - 1))
        elif key == Qt.Key_Left and not is_cmd:
            self.slider.setValue(max(self.frame - 1, 0))
        elif key == Qt.Key_Right and is_cmd:
            self.play_speed = 0.5
            self.frame_accumulator = 0.0
            self.timer.start()
        elif key == Qt.Key_Left and is_cmd:
            self.play_speed = -0.5
            self.frame_accumulator = 0.0
            self.timer.start()
        elif key == Qt.Key_W:
            self.camera_move(0, 80)
        elif key == Qt.Key_S:
            self.camera_move(0, -80)
        elif key == Qt.Key_A:
            self.camera_move(-80, 0)
        elif key == Qt.Key_D:
            self.camera_move(80, 0)
        elif key == Qt.Key_R:
            self.camera_rotate(+5)
        elif key == Qt.Key_E:
            self.camera_rotate(-5)
        elif key == Qt.Key_Q:
            self.camera_zoom(1.15)
        elif key == Qt.Key_Z:
            self.camera_zoom(0.87)
        else:
            super().keyPressEvent(event)

    def keyReleaseEvent(self, event):
        if event.isAutoRepeat():
            return
        if event.key() in (Qt.Key_Right, Qt.Key_Left) and not self.playing:
            self.timer.stop()
        else:
            super().keyReleaseEvent(event)

    # camera movement helpers
    def camera_move(self, dx, dy):
        camera = self.plotter.renderer.GetActiveCamera()
        camera.OrthogonalizeViewUp()
        forward = np.array(camera.GetDirectionOfProjection())
        up      = np.array(camera.GetViewUp())
        right   = np.cross(forward, up)
        right  /= np.linalg.norm(right)
        up_vec  = np.cross(right, forward)
        delta   = right * dx + up_vec * dy
        camera.SetPosition(np.array(camera.GetPosition()) + delta)
        camera.SetFocalPoint(np.array(camera.GetFocalPoint()) + delta)
        self.plotter.render()

    def camera_rotate(self, degrees):
        camera = self.plotter.renderer.GetActiveCamera()
        camera.Azimuth(degrees)
        camera.OrthogonalizeViewUp()
        self.plotter.render()

    def camera_zoom(self, factor):
        self.plotter.renderer.GetActiveCamera().Zoom(factor)
        self.plotter.render()


## Run 3D viewer
def main():
    root = os.path.join("data", "raw", "WI")
    if not os.path.isdir(root):
        print(f"Root folder not found: {root}")
        sys.exit(1)

    app    = QApplication(sys.argv)
    window = MainWindow(root)
    window.show()
    sys.exit(app.exec_())


if __name__ == "__main__":
    main()

