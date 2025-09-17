# Gemini API Video Processor

This project provides tools to download videos from Oracle Tube/Kaltura sources and process them using Google's Gemini AI for summarization, transcription, and detailed analysis.

## Features

- **Video Download**: Download HLS videos from otube/kaltura URLs using `otube.sh`
- **AI Analysis**: Use Gemini API to generate video summaries, transcriptions, and detailed metadata
- **YouTube Support**: Summarize YouTube videos directly via URL
- **Environment Management**: Easy setup of API keys via `.env` file

## Prerequisites

- Python 3.7+
- ffmpeg (for video downloading)
- curl (for video downloading)
- Google Gemini API key

## Installation

1. Clone or download this repository

2. Install Python dependencies:

   ```bash
   pip install -U google-genai
   ```

3. Set up your environment:
   - Create a `.env` file in the project root
   - Add your Gemini API key:

     ```bash
     GEMINI_API_KEY=your_api_key_here
     ```

## Usage

### 1. Source Environment Variables

Before running any scripts, source your environment variables:

```bash
source source_env.sh
```

### 2. Download a Video

Use `otube.sh` to download videos from otube/kaltura URLs:

```bash
./otube.sh "https://example.com/playlist.m3u8" output.mp4
```

Optional parameters:

- `--referer URL`: Set referer header
- `--ua "User-Agent"`: Set user agent

### 3. Analyze Video with Gemini

Use `gen_ai.py` to upload and analyze a downloaded video:

```bash
python gen_ai.py
```

This will:

- Upload the video file (`output-1.mp4` by default)
- Generate a summary
- Provide detailed metadata in table format
- Include complete transcription
- Describe all actions in the video

### 4. Summarize YouTube Video

Use `youtube.py` to summarize a YouTube video directly:

```bash
python youtube.py
```

You'll need to modify the script to accept the YouTube URL as an argument or input.

## Files Description

- `gen_ai.py`: Main script for video analysis using Gemini API
- `youtube.py`: Script for summarizing YouTube videos
- `otube.sh`: Bash script for downloading HLS videos
- `source_env.py`: Python script to source environment variables (legacy)
- `source_env.sh`: Shell script to export environment variables
- `.env`: Environment file for API keys (not committed to git)
- `.gitignore`: Git ignore rules for Python projects and media files

## Configuration

- Update the video file path in `gen_ai.py` if needed (currently set to `./output-1.mp4`)
- Modify prompts in the scripts to customize AI analysis
- Adjust model names if using different Gemini models

## Troubleshooting

- Ensure your `.env` file contains the correct `GEMINI_API_KEY`
- Run `source source_env.sh` in each new terminal session
- Check that ffmpeg and curl are installed for video downloading
- Verify API key permissions for Gemini API usage

## License

This project is for educational and personal use. Please respect copyright and terms of service for video content and APIs.
