# Early Acquisition of Reversed Bike Control

*Early Acquisition of Reversed Bike Control* is my Master's Thesis (Technical University of Munich, 2026) about the reversed bike. A reversed bike changes the relation between handlebar movement and front wheel direction. This makes established normal bike control incompatible with the task.

The thesis investigates participants' first exposure to a reversed bike. Across a single trial-by-trial session, we examined task performance, riding kinematics, and roll-steering coupling. All trials were recorded as 3D marker trajectories using a Vicon motion capture system. A MATLAB processing pipeline cleans and reconstructs the bike marker data, detects trial events, and computes 3D riding kinematics.

*As the thesis might become part of a publication, this repository only includes the processing pipeline but no analysis or results.*  
*For any questions or more info, feel free to reach out via [LinkedIn](https://www.linkedin.com/in/richardpiekara/).*

| **Normal bike mechanism** | **Reversed bike mechanism** |
| :---: | :---: |
| ![Normal bike mechanism](attachments/normal_bike_mechanism.gif) | ![Reversed bike mechanism](attachments/reversed_bike_mechanism.gif) |

https://github.com/user-attachments/assets/6b741e01-b588-4cf5-a9b9-4ea47a977dee

**Example 3D motion-capture trial.**  
**Left:** side view with feet-up, feet-down, and the 6.5 m ceiling (measured at the luggage rack marker).  
**Right:** front/top view showing the bike-rider skeleton and lateral deviation.

### Reconstruction & 3D Kinematics

- **Bike Calibration (`02_preprocessing/run_master_calibration.m`):**
  - Dedicated static trials define a local coordinate system and rigid reference model for the normal and reversed bike. 
  - From dedicated dynamic handlebar and bike lean trials, the steering and roll axes are estimated via PCA (direction of least variance). Fixed rotational centers are obtained by fitting circles to the marker trajectories perpendicular to each axis.
- **Rigid-Body & 1-DoF Reconstruction (`02_preprocessing/`):** 
  - For each time frame, every 3-marker triplet of the 5 bike frame markers is aligned to the calibrated model via the Kabsch algorithm to predict all frame positions. The best-fitting triplet flags markers outside a 10 mm tolerance as outliers (`filter_frame.m`), which are then reconstructed via Kabsch using all remaining valid markers (`reconstruct_frame.m`).
  - Handlebar markers are checked for label swaps, inter-marker distance, steering-angle consistency, and radial/axial offset relative to the calibrated steering axis (`filter_handlebar.m`). Whenever one handlebar marker is missing or flagged, its 3D position is reconstructed by inferring the steering angle from the remaining valid marker and rotating the calibrated model around the steering axis (`reconstruct_handlebar.m`).
- **3D Kinematics (`06_postprocessing/`):** 
  - Transforming the handlebar vector and lab gravity into the instantaneous local bike frame via per-frame Kabsch yields 3D steering angles free of roll-induced crosstalk (`calculate_steering_3D.m`) and 3D roll angles robust to heading changes (`calculate_roll_3D.m`). 
  - Tracking the fixed rotational center on the roll axis provides lean-free lateral deviation (`calculate_deviation.m`).

### Processing Pipeline

![Processing Pipeline](attachments/pipeline.svg)

- `01_extracting/` - Reads raw `.c3d` files via `ezc3d`, maps trial metadata, and saves structured `.mat` files.
- `02_preprocessing/` - Builds bike calibration models, patches missing markers, filters and reconstructs bike trajectories, fills gaps, and applies Savitzky-Golay smoothing.
- `03_marker_validation/` - Detects remaining NaNs, jumps, and deviations with an interactive GUI for manual review and correction.
- `04_auto_segmentation/` - Estimates static baselines and automatically detects launch, feetup, and stop events.
- `05_manual_segmentation/` - Interactive verification tool to review and adjust detected trial events.
- `06_postprocessing/` - Applies a 6 Hz Butterworth filter, computes 3D steering, roll, and lateral deviation, and adds the 6.5 m ceiling stop.
- `calculation/`, `utils/`, `visualization/` - Shared kinematic calculations, helper functions, and plotting tools. It also contains a Python 3D trial viewer to view the `.c3d` trial files. 
- `project_setup.m` - Setup script that adds all project folders to the MATLAB path.
- `data/` – Contains raw `.c3d` recordings, generated outputs, and configuration files (not included in this repository).

**Requirements**
- MATLAB (tested with R2025b) with Parallel Computing Toolbox (parpool, parfor), Signal Processing Toolbox (butter, filtfilt, sgolayfilt), Statistics and Machine Learning Toolbox (prctile), Mapping Toolbox (wrapToPi).
- [ezc3d](https://github.com/pyomeca/ezc3d) MATLAB bindings for importing the c3d files in `01_extracting/ezc3d/`.
- Optional: For the Python 3D viewer in `visualization/view_trial.py` you need Python 3 with numpy, ezc3d, PyQt5, pyvista, and pyvistaqt.

