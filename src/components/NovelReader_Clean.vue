<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from "vue";
import ReaderHeader from "./ReaderComponents/ReaderHeader.vue";
import TextContent from "./ReaderComponents/TextContent.vue";
import UploadSection from "./ReaderComponents/UploadSection.vue";
import ControlButtons from "./ReaderControls/ControlButtons.vue";
import ProgressBar from "./ReaderControls/ProgressBar.vue";
import SettingsModal from "./ReaderSettings/SettingsModal.vue";
import ChapterModal from "./ReaderComponents/ChapterModal.vue";

// ========== 类型定义 ==========
interface ReadingRecord {
  fileName: string;
  content: string;
  currentLineIndex: number;
  fontSize: number;
  timestamp: number;
}

interface ChapterInfo {
  title: string;
  lineIndex: number;
  lineNumber: number;
}

interface NovelReaderState {
  fileName: string;
  lines: string[];
  fileContent: string;
  currentLineIndex: number;
  fontSize: number;
  isReading: boolean;
  showSettings: boolean;
  isSpeaking: boolean;
  speechSynth: SpeechSynthesis | null;
  availableVoices: SpeechSynthesisVoice[];
  selectedVoice: SpeechSynthesisVoice | null;
  speechRate: number;
  volume: number;
  autoReadEnabled: boolean;
  autoReadSpeed: number;
  autoReadTimer: number | null;
  savedRecords: ReadingRecord[];
  chapters: ChapterInfo[];
  showChapterList: boolean;
  enablePagination: boolean;
  linesPerPage: number;
  currentPage: number;
}

// ========== 状态初始化 ==========
const state = ref<NovelReaderState>({
  fileName: "",
  lines: [],
  fileContent: "",
  currentLineIndex: 0,
  fontSize: 18,
  isReading: false,
  showSettings: false,
  isSpeaking: false,
  speechSynth: null,
  availableVoices: [],
  selectedVoice: null,
  speechRate: 1.0,
  volume: 1.0,
  autoReadEnabled: false,
  autoReadSpeed: 3000,
  autoReadTimer: null,
  savedRecords: [],
  chapters: [],
  showChapterList: false,
  enablePagination: true,
  linesPerPage: 10,
  currentPage: 0,
});

const fileInputRef = ref<HTMLInputElement | null>(null);
