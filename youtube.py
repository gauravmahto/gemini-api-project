#!/usr/bin/env python3
"""
Summarize a YouTube video with Gemini (YouTube URL path).

Requirements:
  pip install -U google-genai

Env:
  GOOGLE_API_KEY=<your key>
"""

import os
import sys
import time

from google import genai
from google.genai import types
from google.genai.errors import APIError, ClientError, ServerError

MODEL_NAME = "models/gemini-2.5-flash"
YOUTUBE_URL = "https://www.youtube.com/watch?v=KtLv_gAzb1U"
OUTPUT_FILE = "video_summary.txt"

USER_PROMPT = (
    "Summarize the video. Then:\n"
    "1. Provide a table (Markdown) with Section/Topic, Key Points, Timestamps.\n"
    "2. Provide a transcript-style outline with timestamps.\n"
    "3. List tools/resources mentioned.\n"
    "4. Mention anything unclear or missing.\n"
)

def get_client() -> genai.Client:
    api_key = os.getenv("GOOGLE_API_KEY")
    if not api_key:
        sys.exit("ERROR: Please set GOOGLE_API_KEY environment variable.")
    return genai.Client(api_key=api_key)

def summarize_youtube(youtube_url: str) -> str:
    client = get_client()

    contents = types.Content(
        parts=[
            types.Part(file_data=types.FileData(file_uri=youtube_url)),
            types.Part(text=USER_PROMPT),
        ]
    )

    try:
        resp = client.models.generate_content(model=MODEL_NAME, contents=contents)
    except (APIError, ClientError, ServerError) as e:
        print(f"[ERROR] API call failed: {e}")
        sys.exit(2)

    if getattr(resp, "text", None):
        return resp.text
    if hasattr(resp, "candidates") and resp.candidates:
        parts = resp.candidates[0].content.parts if resp.candidates[0].content else []
        return "\n".join(getattr(p, "text", "") for p in parts if getattr(p, "text", ""))
    return ""

if __name__ == "__main__":
    url = sys.argv[1] if len(sys.argv) > 1 else YOUTUBE_URL
    outfile = sys.argv[2] if len(sys.argv) > 2 else OUTPUT_FILE

    print(f"Generating content from YouTube URL: {url}")
    text = summarize_youtube(url)

    if text:
        with open(outfile, "w", encoding="utf-8") as f:
            f.write(text)
        print(f"\n--- Response (first 600 chars) ---\n{text[:600]}\n...")
        print(f"\nSaved full content to: {outfile}")
    else:
        print("No content generated.")
