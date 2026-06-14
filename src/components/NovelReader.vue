<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from "vue";
import ChapterModal from "./ReaderComponents/ChapterModal.vue";
import SettingsModal from "./ReaderSettings/SettingsModal.vue";
import TextContent from "./ReaderComponents/TextContent.vue";
import UploadSection from "./ReaderComponents/UploadSection.vue";
import ControlButtons from "./ReaderControls/ControlButtons.vue";
import ProgressBar from "./ReaderControls/ProgressBar.vue";

interface ReadingRecord {
  fileName: string;
  content?: string;
  currentLineIndex: number;
  fontSize?: number;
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
  currentLineIndex: number; // 当前朗读位置（也是高亮位置）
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
const contentContainerRef = ref<HTMLDivElement | null>(null);
const textContentRef = ref<InstanceType<typeof import("./ReaderComponents/TextContent.vue").default> | null>(null);

const formatTime = (timestamp: number) => {
  const now = Date.now();
  const diff = now - timestamp;

  const minutes = Math.floor(diff / 60000);
  const hours = Math.floor(diff / 3600000);
  const days = Math.floor(diff / 86600000);

  if (minutes < 1) return "刚刚";
  if (minutes < 60) return `${minutes}分钟前`;
  if (hours < 24) return `${hours}小时前`;
  if (days < 7) return `${days}天前`;

  const date = new Date(timestamp);
  return `${date.getMonth() + 1}/${date.getDate()}`;
};

const loadReadingRecords = () => {
  try {
    const records = localStorage.getItem("novel-reading-records");
    if (records) {
      state.value.savedRecords = JSON.parse(records);
      console.log(`已加载 ${state.value.savedRecords.length} 条阅读记录`);
    }
  } catch (error) {
    console.error("加载阅读记录失败:", error);
  }
};

const loadReaderSettings = () => {
  try {
    const settings = localStorage.getItem("novel-reader-settings");
    if (settings) {
      const parsed = JSON.parse(settings);
      if (parsed.fontSize !== undefined) state.value.fontSize = parsed.fontSize;
      if (parsed.enablePagination !== undefined) state.value.enablePagination = parsed.enablePagination;
      if (parsed.linesPerPage !== undefined) state.value.linesPerPage = parsed.linesPerPage;
      if (parsed.speechRate !== undefined) state.value.speechRate = parsed.speechRate;
      if (parsed.autoReadSpeed !== undefined) state.value.autoReadSpeed = parsed.autoReadSpeed;
      if (parsed.volume !== undefined) state.value.volume = parsed.volume;
      console.log("已加载保存的阅读设置");
    }
  } catch (error) {
    console.error("加载阅读设置失败:", error);
  }
};

interface ReaderSettings {
  fontSize: number;
  enablePagination: boolean;
  linesPerPage: number;
  speechRate: number;
  autoReadSpeed: number;
  volume: number;
}

const calculatePageForDisplayIndex = (displayLineIndex: number): number => {
  if (!state.value.enablePagination || !textContentRef.value) return 0;
  
  const pageStartIndicesRef = (textContentRef.value as any).pageStartIndices;
  if (!pageStartIndicesRef) return 0;
  
  const pageStartIndices = pageStartIndicesRef.value || pageStartIndicesRef;
  for (let i = pageStartIndices.length - 1; i >= 0; i--) {
    if (pageStartIndices[i] <= displayLineIndex) {
      return i;
    }
  }
  return 0;
};

const handleApplySettings = (settings: ReaderSettings) => {
  state.value.fontSize = settings.fontSize;
  state.value.enablePagination = settings.enablePagination;
  state.value.linesPerPage = settings.linesPerPage;
  state.value.speechRate = settings.speechRate;
  state.value.autoReadSpeed = settings.autoReadSpeed;
  state.value.volume = settings.volume;
  
  if (state.value.enablePagination && textContentRef.value) {
    const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
    if (lineToParagraphMapRef) {
      const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
      const displayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex);
      if (displayLineIndex >= 0) {
        state.value.currentPage = calculatePageForDisplayIndex(displayLineIndex);
      }
    }
  }
  
  if (state.value.autoReadEnabled) {
    stopAutoRead();
    setTimeout(() => startAutoRead(), 50);
  }
  
  console.log("设置已应用");
};

const saveReadingRecord = () => {
  if (!state.value.fileName || !state.value.fileContent) return;

  const record: ReadingRecord = {
    fileName: state.value.fileName,
    content: state.value.fileContent,
    currentLineIndex: state.value.currentLineIndex,
    fontSize: state.value.fontSize,
    timestamp: Date.now(),
  };

  const existingIndex = state.value.savedRecords.findIndex(
    (r) => r.fileName === record.fileName
  );
  if (existingIndex >= 0) {
    state.value.savedRecords[existingIndex] = record;
    console.log(`更新阅读记录：${record.fileName}`);
  } else {
    if (state.value.savedRecords.length >= 10) {
      state.value.savedRecords.shift();
    }
    state.value.savedRecords.push(record);
    console.log(`新增阅读记录：${record.fileName}`);
  }

  try {
    localStorage.setItem(
      "novel-reading-records",
      JSON.stringify(state.value.savedRecords)
    );
  } catch (error) {
    console.error("保存阅读记录失败:", error);
    if (error instanceof DOMException && error.name === "QuotaExceededError") {
      console.warn("localStorage 存储空间不足，尝试清理旧记录...");
      if (state.value.savedRecords.length > 0) {
        state.value.savedRecords.shift();
        try {
          localStorage.setItem(
            "novel-reading-records",
            JSON.stringify(state.value.savedRecords)
          );
          console.log("清理旧记录后保存成功");
        } catch (e) {
          console.error("清理后仍无法保存:", e);
        }
      }
    }
  }
};

const loadReadingRecord = (record: ReadingRecord) => {
  state.value.fileName = record.fileName;
  if (!record.content) return; // 安全检查
  
  state.value.fileContent = record.content!;
  state.value.lines = record.content!.split("\n").filter((line) => line.trim());
  state.value.currentLineIndex = record.currentLineIndex;
  state.value.fontSize = record.fontSize || 18; // 默认值
  state.value.isReading = true;

  state.value.chapters = parseChapters(record.content!);

  setTimeout(() => {
    if (state.value.enablePagination && textContentRef.value) {
      const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
      if (lineToParagraphMapRef) {
        const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
        const displayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex);
        if (displayLineIndex >= 0) {
          state.value.currentPage = calculatePageForDisplayIndex(displayLineIndex);
        }
      }
    }
  }, 100);

  console.log(
    `已恢复阅读记录：${record.fileName} - 第 ${record.currentLineIndex + 1} 行`
  );
  console.log(`解析到 ${state.value.chapters.length} 个章节`);
};

const deleteReadingRecord = (fileName: string) => {
  const index = state.value.savedRecords.findIndex(
    (r) => r.fileName === fileName
  );
  if (index >= 0) {
    state.value.savedRecords.splice(index, 1);
    try {
      localStorage.setItem(
        "novel-reading-records",
        JSON.stringify(state.value.savedRecords)
      );
      console.log(`已删除阅读记录：${fileName}`);
    } catch (error) {
      console.error("删除阅读记录失败:", error);
    }
  }
};

const clearAllRecords = () => {
  state.value.savedRecords = [];
  try {
    localStorage.removeItem("novel-reading-records");
    console.log("已清除所有阅读记录");
  } catch (error) {
    console.error("清除记录失败:", error);
  }
};

const parseChapters = (content: string) => {
  const lines = content.split("\n").filter((line) => line.trim());
  const chapters: ChapterInfo[] = [];

  const chapterPatterns = [
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*章\s*\S?.*/,
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*节\s*\S?.*/,
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*卷\s*\S?.*/,
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*部\s*\S?.*/,
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*集\s*\S?.*/,
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*回\s*\S?.*/,
    /^Chapter\s+\d+.*$/i,
    /^\d+\.\s+\S.*/,
    /^【[^】]+】/,
    /^\[[^\]]+\]/,
  ];

  lines.forEach((line, index) => {
    const trimmedLine = line.trim();

    for (const pattern of chapterPatterns) {
      const match = trimmedLine.match(pattern);
      if (match) {
        const title = match[0];
        chapters.push({
          title: title,
          lineIndex: index,
          lineNumber: index + 1,
        });
        break;
      }
    }
  });

  console.log(`解析到 ${chapters.length} 个章节`);
  return chapters;
};

const goToChapter = (chapter: ChapterInfo) => {
  if (chapter.lineIndex >= 0 && chapter.lineIndex < state.value.lines.length) {
    state.value.currentLineIndex = chapter.lineIndex;
    saveReadingRecord();
    
    if (state.value.enablePagination && textContentRef.value) {
      const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
      const pageStartIndicesRef = (textContentRef.value as any).pageStartIndices;
      
      if (lineToParagraphMapRef && pageStartIndicesRef) {
        const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
        const pageStartIndices = pageStartIndicesRef.value || pageStartIndicesRef;
        
        const displayLineIndex = lineToParagraphMap.indexOf(chapter.lineIndex);
        if (displayLineIndex >= 0) {
          for (let i = pageStartIndices.length - 1; i >= 0; i--) {
            if (pageStartIndices[i] <= displayLineIndex) {
              state.value.currentPage = i;
              break;
            }
          }
        }
      }
    }
    
    state.value.showChapterList = false;
    console.log(`已跳转到章节：${chapter.title}`);
  }
};

const initSpeechSynthesis = () => {
  if ("speechSynthesis" in window) {
    state.value.speechSynth = window.speechSynthesis;

    const loadVoices = () => {
      state.value.availableVoices = speechSynthesis.getVoices();
      const zhVoice = state.value.availableVoices.find(
        (voice) => voice.lang.includes("zh") || voice.lang.includes("CN")
      );
      if (zhVoice) {
        state.value.selectedVoice = zhVoice;
      }
    };

    loadVoices();

    if (speechSynthesis.onvoiceschanged !== undefined) {
      speechSynthesis.onvoiceschanged = loadVoices;
    }
  } else {
    console.warn("浏览器不支持语音合成");
  }
};

const speakCurrentLine = () => {
  if (!state.value.speechSynth || !state.value.isSpeaking) return;

  const currentLine = state.value.lines[state.value.currentLineIndex];
  if (!currentLine) return;

  state.value.speechSynth.cancel();

  setTimeout(() => {
    if (!state.value.isSpeaking) return;

    const utterance = new SpeechSynthesisUtterance(currentLine);

    if (state.value.selectedVoice) {
      utterance.voice = state.value.selectedVoice;
    }

    utterance.rate = state.value.speechRate;
    utterance.volume = state.value.volume;

    utterance.onend = () => {
      console.log(`第 ${state.value.currentLineIndex + 1} 行朗读完成`);

      if (
        !state.value.isSpeaking ||
        state.value.currentLineIndex >= state.value.lines.length - 1
      ) {
        if (state.value.currentLineIndex >= state.value.lines.length - 1) {
          state.value.isSpeaking = false;
          if (state.value.autoReadEnabled) {
            stopAutoRead();
          }
          console.log("已读到最后一页最后一行");
        }
        return;
      }

      if (!state.value.isSpeaking) return;

      let shouldGoToNextPage = false;
      
      if (state.value.enablePagination && textContentRef.value) {
          const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
          const pageStartIndicesRef = (textContentRef.value as any).pageStartIndices;
          
          if (lineToParagraphMapRef && pageStartIndicesRef) {
            const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
            const pageStartIndices = pageStartIndicesRef.value || pageStartIndicesRef;
            
            const currentDisplayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex);
            const nextDisplayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex + 1);
            
            if (currentDisplayLineIndex >= 0 && nextDisplayLineIndex >= 0) {
              const currentPage = calculatePageForDisplayIndex(currentDisplayLineIndex);
              const nextPage = calculatePageForDisplayIndex(nextDisplayLineIndex);
              if (nextPage > currentPage) {
                shouldGoToNextPage = true;
              }
            }
          }
        }

      if (shouldGoToNextPage) {
        state.value.currentPage++;
        state.value.currentLineIndex++;
        saveReadingRecord();
        console.log(
          `自动翻到第 ${state.value.currentPage + 1} 页，从第 ${
            state.value.currentLineIndex + 1
          } 行开始`
        );
      } else {
        state.value.currentLineIndex++;
        saveReadingRecord();
        console.log(`已跳转到第 ${state.value.currentLineIndex + 1} 行`);
      }

      speakCurrentLine();
    };

    utterance.onerror = (event) => {
      console.warn("语音合成错误:", event.error);

      if (event.error !== "interrupted" && event.error !== "canceled") {
        console.warn("尝试重新初始化语音合成...");
        initSpeechSynthesis();

        setTimeout(() => {
          if (state.value.isSpeaking) {
            speakCurrentLine();
          }
        }, 1000);
      }
    };

    try {
      state.value.speechSynth?.speak(utterance);
      console.log(`开始朗读第 ${state.value.currentLineIndex + 1} 行`);
    } catch (error) {
      console.error("启动语音失败:", error);
      initSpeechSynthesis();
    }
  }, 100);
};

const toggleSpeaking = () => {
  if (!state.value.speechSynth) {
    alert("您的浏览器不支持语音合成功能");
    return;
  }

  state.value.isSpeaking = !state.value.isSpeaking;

  if (state.value.isSpeaking) {
    speakCurrentLine();
  } else {
    state.value.speechSynth.cancel();
    if (state.value.autoReadEnabled) {
      stopAutoRead();
    }
  }
};

const stopSpeaking = () => {
  if (state.value.speechSynth) {
    state.value.speechSynth.cancel();
    state.value.isSpeaking = false;
  }
};

const changeVoice = (voiceIndex: number) => {
  if (voiceIndex >= 0 && voiceIndex < state.value.availableVoices.length) {
    state.value.selectedVoice = state.value.availableVoices[voiceIndex] || null;
    if (state.value.isSpeaking) {
      stopSpeaking();
      setTimeout(() => speakCurrentLine(), 100);
    }
  }
};

const progress = computed(() => {
  if (state.value.lines.length === 0) return 0;
  return Math.round(
    ((state.value.currentLineIndex + 1) / state.value.lines.length) * 100
  );
});

const currentReadingPage = computed(() => {
  if (!state.value.enablePagination) return 0;
  
  if (textContentRef.value) {
    const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
    if (lineToParagraphMapRef) {
      const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
      const displayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex);
      if (displayLineIndex >= 0) {
        return calculatePageForDisplayIndex(displayLineIndex);
      }
    }
  }
  
  return state.value.currentPage;
});

const isOnReadingPage = computed(() => {
  if (!state.value.enablePagination) return true;
  return state.value.currentPage === currentReadingPage.value;
});

const detectEncoding = (buffer: ArrayBuffer): string => {
  const bytes = new Uint8Array(buffer);
  
  if (bytes.length >= 2) {
    if (bytes[0] === 0xFF && bytes[1] === 0xFE) return "UTF-16LE";
    if (bytes[0] === 0xFE && bytes[1] === 0xFF) return "UTF-16BE";
    if (bytes.length >= 3 && bytes[0] === 0xEF && bytes[1] === 0xBB && bytes[2] === 0xBF) return "UTF-8";
  }
  
  const scores: { GBK: number; GB2312: number; 'UTF-8': number; GB18030: number } = {
    GBK: 0,
    GB2312: 0,
    'UTF-8': 0,
    GB18030: 0
  };
  
  let totalChars = 0;
  
  for (let i = 0; i < bytes.length; i++) {
    const currentByte = bytes[i]!;
    if (currentByte < 0x80) {
      scores['UTF-8'] += 1;
      scores.GBK += 1;
      scores.GB2312 += 1;
      scores.GB18030 += 1;
      totalChars++;
    } else if (i + 1 < bytes.length) {
      const high = bytes[i]!;
      const low = bytes[i + 1]!;
      
      if ((high >= 0x81 && high <= 0xFE) && (low >= 0x40 && low <= 0xFE && low !== 0x7F)) {
        scores.GBK += 2;
        scores.GB18030 += 2;
        
        if ((high >= 0xA1 && high <= 0xF7) && (low >= 0xA1 && low <= 0xFE)) {
          scores.GB2312 += 2;
        }
      } else if ((high >= 0x81 && high <= 0xFE) && (low >= 0x00 && low <= 0x3F)) {
        scores.GB18030 += 2;
      }
      
      totalChars += 2;
      i++;
    } else {
      scores['UTF-8'] += 0.5;
      totalChars++;
    }
  }
  
  if (totalChars > 0) {
    scores.GBK /= totalChars;
    scores.GB2312 /= totalChars;
    scores['UTF-8'] /= totalChars;
    scores.GB18030 /= totalChars;
  }
  
  if (scores.GB18030 > 0.6 || scores.GBK > 0.6) {
    if (scores.GB18030 >= scores.GBK) {
      return 'GB18030';
    }
    return 'GBK';
  }
  
  if (scores['UTF-8'] > 0.9) {
    return 'UTF-8';
  }
  
  const hasInvalidUtf8 = hasInvalidUtf8Sequence(bytes);
  if (hasInvalidUtf8) {
    return 'GB18030';
  }
  
  return 'UTF-8';
};

const hasInvalidUtf8Sequence = (bytes: Uint8Array): boolean => {
  let i = 0;
  while (i < bytes.length) {
    const byte = bytes[i]!;
    if (byte < 0x80) {
      i++;
    } else if ((byte & 0xE0) === 0xC0) {
      if (i + 1 >= bytes.length || (bytes[i + 1]! & 0xC0) !== 0x80) return true;
      i += 2;
    } else if ((byte & 0xF0) === 0xE0) {
      if (i + 2 >= bytes.length || (bytes[i + 1]! & 0xC0) !== 0x80 || (bytes[i + 2]! & 0xC0) !== 0x80) return true;
      i += 3;
    } else if ((byte & 0xF8) === 0xF0) {
      if (i + 3 >= bytes.length || (bytes[i + 1]! & 0xC0) !== 0x80 || (bytes[i + 2]! & 0xC0) !== 0x80 || (bytes[i + 3]! & 0xC0) !== 0x80) return true;
      i += 4;
    } else {
      return true;
    }
  }
  return false;
};

const decodeWithMultipleEncodings = (buffer: ArrayBuffer): string => {
  const encodings = ['GB18030', 'GBK', 'GB2312', 'UTF-8', 'Big5', 'EUC-JP', 'Shift_JIS'];
  
  const detected = detectEncoding(buffer);
  encodings.unshift(detected);
  
  const uniqueEncodings = [...new Set(encodings)];
  
  for (const enc of uniqueEncodings) {
    try {
      const decoder = new TextDecoder(enc, { fatal: true });
      const content = decoder.decode(buffer);
      if (!containsInvalidUnicode(content)) {
        return content;
      }
    } catch {
      continue;
    }
  }
  
  const fallbackDecoder = new TextDecoder('GB18030');
  return fallbackDecoder.decode(buffer);
};

const containsInvalidUnicode = (text: string): boolean => {
  for (const char of text) {
    const code = char.charCodeAt(0);
    if (code === 0xFFFD || (code >= 0xD800 && code <= 0xDFFF)) {
      return true;
    }
  }
  return false;
};

const handleFileUpload = (event: Event, userEncoding: string = 'auto') => {
  const target = event.target as HTMLInputElement;
  const file = target.files?.[0];

  if (!file) return;

  state.value.fileName = file.name;

  const reader = new FileReader();
  reader.onload = (e) => {
    const buffer = e.target?.result as ArrayBuffer;
    let content: string;

    if (userEncoding === 'auto') {
      content = decodeWithMultipleEncodings(buffer);
    } else {
      try {
        const decoder = new TextDecoder(userEncoding, { fatal: true });
        content = decoder.decode(buffer);
      } catch {
        const decoder = new TextDecoder('GB18030');
        content = decoder.decode(buffer);
      }
    }

    const existingRecord = state.value.savedRecords.find(
      (r) => r.fileName === file.name
    );

    if (existingRecord) {
      loadReadingRecord(existingRecord);
      console.log(`已恢复《${file.name}》的阅读进度`);
    } else {
      state.value.fileContent = content;
      state.value.lines = content.split("\n").filter((line) => line.trim());
      state.value.currentLineIndex = 0;
      state.value.isReading = true;

      state.value.chapters = parseChapters(content);
      console.log(`解析到 ${state.value.chapters.length} 个章节`);

      saveReadingRecord();
    }

    stopSpeaking();
  };
  reader.readAsArrayBuffer(file);

  target.value = "";
};

const previousPage = () => {
  if (!state.value.enablePagination) return;

  if (state.value.currentPage > 0) {
    state.value.currentPage--;
    // 翻页时不改变 currentLineIndex，保持朗读进度不变
    saveReadingRecord();
    // 不在这里调用 speakCurrentLine()，让朗读继续自然进行
  }
};

const nextPage = () => {
  if (!state.value.enablePagination) return;

  const maxPage = totalPages.value - 1;
  if (state.value.currentPage < maxPage) {
    state.value.currentPage++;
    // 翻页时不改变 currentLineIndex，保持朗读进度不变
    saveReadingRecord();
    // 不在这里调用 speakCurrentLine()，让朗读继续自然进行
  }
};

const goToReadingPage = () => {
  if (!state.value.enablePagination) return;
  
  const readingPage = currentReadingPage.value;
  
  if (state.value.currentPage !== readingPage) {
    state.value.currentPage = readingPage;
  }
};

const previousLine = () => {
  if (state.value.currentLineIndex > 0) {
    state.value.currentLineIndex--;
    saveReadingRecord();

    if (state.value.isSpeaking) {
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      speakCurrentLine();
    }
  }
};

const nextLine = () => {
  if (state.value.isSpeaking) return;

  if (state.value.currentLineIndex < state.value.lines.length - 1) {
    state.value.currentLineIndex++;
    saveReadingRecord();
  }
};

const goToLine = (index: number) => {
  if (index >= 0 && index < state.value.lines.length) {
    const wasSpeaking = state.value.isSpeaking;
    
    state.value.currentLineIndex = index;
    saveReadingRecord();
    
    if (state.value.enablePagination && textContentRef.value) {
      const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
      if (lineToParagraphMapRef) {
        const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
        const displayLineIndex = lineToParagraphMap.indexOf(index);
        if (displayLineIndex >= 0) {
          state.value.currentPage = calculatePageForDisplayIndex(displayLineIndex);
        }
      }
    }
    
    if (wasSpeaking) {
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      speakCurrentLine();
    }
  }
};

const handleLineDoubleClick = (index: number) => {
  if (index >= 0 && index < state.value.lines.length) {
    if (state.value.speechSynth) {
      state.value.speechSynth.cancel();
    }
    
    state.value.currentLineIndex = index;
    saveReadingRecord();
    
    if (state.value.enablePagination && textContentRef.value) {
      const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
      if (lineToParagraphMapRef) {
        const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
        const displayLineIndex = lineToParagraphMap.indexOf(index);
        if (displayLineIndex >= 0) {
          state.value.currentPage = calculatePageForDisplayIndex(displayLineIndex);
        }
      }
    }
    
    state.value.isSpeaking = true;
    state.value.autoReadEnabled = true;
    
    speakCurrentLine();
  }
};

const adjustLinesPerPage = (delta: number) => {
  const newValue = state.value.linesPerPage + delta;
  const oldValue = state.value.linesPerPage;
  state.value.linesPerPage = Math.max(10, Math.min(50, newValue));
  
  if (oldValue !== state.value.linesPerPage && state.value.enablePagination && textContentRef.value) {
    const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
    if (lineToParagraphMapRef) {
      const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
      
      const displayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex);
      if (displayLineIndex >= 0) {
        state.value.currentPage = calculatePageForDisplayIndex(displayLineIndex);
      }
    }
    saveReadingRecord();
  }
};

const handleProgressChange = (event: Event) => {
  const target = event.target as HTMLInputElement;
  const newIndex = parseInt(target.value);
  
  if (newIndex >= 0 && newIndex < state.value.lines.length) {
    // 进度条翻页只改变页面，不改变阅读位置（currentLineIndex）
    if (state.value.enablePagination && textContentRef.value) {
      const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
      if (lineToParagraphMapRef) {
        const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
        const displayLineIndex = lineToParagraphMap.indexOf(newIndex);
        if (displayLineIndex >= 0) {
          state.value.currentPage = Math.floor(displayLineIndex / state.value.linesPerPage);
        }
      }
    }
  }
};

const toggleReading = () => {
  if (state.value.isReading) {
    state.value.isReading = false;
    stopSpeaking();
    stopAutoRead();
  } else {
    state.value.isReading = true;
  }
};

const increaseFontSize = () => {
  state.value.fontSize = Math.min(state.value.fontSize + 2, 36);
};

const decreaseFontSize = () => {
  state.value.fontSize = Math.max(state.value.fontSize - 2, 12);
};

const totalPages = computed(() => {
  if (!state.value.enablePagination) return 1;
  if (textContentRef.value) {
    return textContentRef.value.totalPages;
  }
  return Math.ceil(state.value.lines.length / state.value.linesPerPage);
});

const togglePagination = () => {
  state.value.enablePagination = !state.value.enablePagination;
  if (state.value.enablePagination && textContentRef.value) {
    const lineToParagraphMapRef = (textContentRef.value as any).lineToParagraphMap;
    if (lineToParagraphMapRef) {
      const lineToParagraphMap = lineToParagraphMapRef.value || lineToParagraphMapRef;
      const displayLineIndex = lineToParagraphMap.indexOf(state.value.currentLineIndex);
      if (displayLineIndex >= 0) {
        state.value.currentPage = calculatePageForDisplayIndex(displayLineIndex);
      }
    }
  }
  console.log(`分页模式已${state.value.enablePagination ? "开启" : "关闭"}`);
};

const startAutoRead = () => {
  if (state.value.autoReadEnabled || !state.value.isReading) return;

  state.value.autoReadEnabled = true;

  if (state.value.isSpeaking) {
    return;
  }

  autoReadNextLine();
  state.value.autoReadTimer = window.setInterval(() => {
    if (!state.value.isSpeaking) {
      autoReadNextLine();
    }
  }, state.value.autoReadSpeed);
};

const stopAutoRead = () => {
  if (!state.value.autoReadEnabled) return;

  state.value.autoReadEnabled = false;

  if (state.value.autoReadTimer !== null) {
    clearInterval(state.value.autoReadTimer);
    state.value.autoReadTimer = null;
  }
};

const toggleAutoRead = () => {
  if (state.value.autoReadEnabled) {
    stopAutoRead();
  } else {
    startAutoRead();
  }
};

const autoReadNextLine = () => {
  if (!state.value.isReading) {
    stopAutoRead();
    return;
  }

  if (state.value.currentLineIndex >= state.value.lines.length - 1) {
    stopAutoRead();
    return;
  }

  nextLine();
};

const setAutoReadSpeed = (speed: number) => {
  state.value.autoReadSpeed = speed;

  if (state.value.autoReadEnabled) {
    stopAutoRead();
    setTimeout(() => startAutoRead(), 50);
  }
};

const setSpeedPreset = (preset: "slow" | "medium" | "fast") => {
  switch (preset) {
    case "slow":
      setAutoReadSpeed(5000);
      break;
    case "medium":
      setAutoReadSpeed(3000);
      break;
    case "fast":
      setAutoReadSpeed(1500);
      break;
  }
};

const handleKeyPress = (event: KeyboardEvent) => {
  if (!state.value.isReading) return;

  switch (event.key) {
    case "ArrowDown":
    case " ":
      event.preventDefault();
      if (state.value.enablePagination) {
        nextPage();
      } else {
        nextLine();
      }
      break;
    case "ArrowUp":
      event.preventDefault();
      if (state.value.enablePagination) {
        previousPage();
      } else {
        previousLine();
      }
      break;
    case "ArrowRight":
      event.preventDefault();
      if (state.value.enablePagination) {
        nextPage();
      }
      break;
    case "ArrowLeft":
      event.preventDefault();
      if (state.value.enablePagination) {
        previousPage();
      }
      break;
    case "l":
    case "L":
      event.preventDefault();
      toggleSpeaking();
      break;
    case "a":
    case "A":
      event.preventDefault();
      toggleAutoRead();
      break;
  }
};

onMounted(() => {
  window.addEventListener("keydown", handleKeyPress);
  initSpeechSynthesis();
  loadReadingRecords();
  loadReaderSettings();
});

onUnmounted(() => {
  window.removeEventListener("keydown", handleKeyPress);
  stopSpeaking();
  stopAutoRead();
});
</script>

<template>
  <div class="novel-reader">
    <!-- 头部 -->
    <header class="reader-header">
      <div class="header-title-group">
        <button 
          v-if="state.isReading" 
          @click="toggleReading"
          class="back-home-btn"
          title="🏠 返回首页"
        >
          🏠
        </button>
        <h1 class="reader-title">{{ state.fileName || '📖 小说阅读器' }}</h1>
        <span v-if="state.isReading" class="progress-badge">{{ progress }}%</span>
      </div>
      <div class="header-actions">
        <button 
          v-if="state.isReading" 
          @click="state.showChapterList = true"
          class="chapter-btn"
          :title="`📑 章节目录 (${state.chapters.length > 0 ? state.chapters.length + '章' : '未检测到章节'})`"
          :disabled="state.chapters.length === 0"
        >
          📑 {{ state.chapters.length > 0 ? `(${state.chapters.length})` : '' }}
        </button>
        
        <button 
          v-if="state.isReading" 
          @click="toggleSpeaking"
          :class="['auto-read-btn', { active: state.isSpeaking }]"
          :title="state.isSpeaking ? '停止朗读' : '开始朗读 (L)'"
        >
          {{ state.isSpeaking ? '🔊' : '🔇' }}
        </button>
        
        <button 
          v-if="state.isReading" 
          @click="toggleAutoRead"
          :class="['voice-btn', { speaking: state.autoReadEnabled }]"
          :title="state.autoReadEnabled ? '停止自动阅读' : '开始自动阅读 (A)'"
        >
          {{ state.autoReadEnabled ? '⏸️' : '▶️' }}
        </button>
        
        <button 
          v-if="state.isReading" 
          @click="state.showSettings = !state.showSettings"
          class="settings-btn"
          :title="'⚙️ 设置'"
        >
          ⚙️
        </button>
      </div>
    </header>

    <!-- 使用子组件 -->
    <ChapterModal
      :show-chapter-list="state.showChapterList"
      :chapters="state.chapters"
      :current-line-index="state.currentLineIndex"
      @update:show-chapter-list="state.showChapterList = $event"
      @go-to-chapter="goToChapter"
    />

    <SettingsModal
      :show-settings="state.showSettings"
      :font-size="state.fontSize"
      :enable-pagination="state.enablePagination"
      :lines-per-page="state.linesPerPage"
      :available-voices="state.availableVoices"
      :selected-voice="state.selectedVoice"
      :is-speaking="state.isSpeaking"
      :auto-read-enabled="state.autoReadEnabled"
      :speech-rate="state.speechRate"
      :auto-read-speed="state.autoReadSpeed"
      :volume="state.volume"
      @update:show-settings="state.showSettings = $event"
      @apply-settings="handleApplySettings"
      @change-voice="changeVoice"
      @toggle-speaking="toggleSpeaking"
      @toggle-auto-read="toggleAutoRead"
    />

    <!-- 主要内容区 -->
    <main class="reader-content">
      <UploadSection
        v-if="!state.isReading"
        :saved-records="state.savedRecords"
        @file-upload="(event, encoding) => handleFileUpload(event, encoding)"
        @load-record="loadReadingRecord"
        @delete-record="deleteReadingRecord"
        @clear-all="clearAllRecords"
      />

      <div v-else class="reading-section">
        <TextContent
          ref="textContentRef"
          :enable-pagination="state.enablePagination"
          :current-page="state.currentPage"
          :lines-per-page="state.linesPerPage"
          :lines="state.lines"
          :current-line-index="state.currentLineIndex"
          :font-size="state.fontSize"
          @line-click="goToLine"
          @line-dblclick="handleLineDoubleClick"
        />

        <ProgressBar
          :current-line-index="state.currentLineIndex"
          :total-lines="state.lines.length"
          @progress-change="handleProgressChange"
        />

        <ControlButtons
          :enable-pagination="state.enablePagination"
          :current-page="state.currentPage"
          :total-pages="totalPages"
          :lines-per-page="state.linesPerPage"
          :is-on-reading-page="isOnReadingPage"
          :is-speaking="state.isSpeaking"
          :current-reading-page="currentReadingPage"
          :is-reading="state.isReading"
          :current-line-index="state.currentLineIndex"
          :total-lines="state.lines.length"
          @previous-page="previousPage"
          @next-page="nextPage"
          @go-to-reading-page="goToReadingPage"
          @previous-line="previousLine"
          @next-line="nextLine"
          @toggle-reading="toggleReading"
        />

        <div class="keyboard-hint-compact">
          💡 ← → 翻页 · L 朗读 · A 自动阅读
        </div>
      </div>
    </main>
  </div>
</template>

<style scoped>
.novel-reader {
  /* width: 95%; */
  max-width: 100%;
  /* margin: 0 auto; */
  min-height: 100vh;
  background-color: #fff;
  box-shadow: 0 0 20px rgba(0, 0, 0, 0.1);
}

.reader-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0.5rem 1.5rem;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  height: 45px;
}

.header-title-group {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  flex: 1;
  min-width: 0;
}

.reader-title {
  margin: 0;
  font-size: 1.2rem;
  font-weight: 600;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  max-width: 70%;
}

.progress-badge {
  background: rgba(255, 255, 255, 0.25);
  padding: 0.2rem 0.5rem;
  border-radius: 12px;
  font-size: 0.85rem;
  font-weight: 600;
  white-space: nowrap;
}

.header-actions {
  display: flex;
  gap: 0.5rem;
}

.settings-btn {
  background: none;
  border: none;
  font-size: 1.5rem;
  cursor: pointer;
  padding: 0.5rem;
  border-radius: 50%;
  transition: background-color 0.3s;
}

.settings-btn:hover {
  background: rgba(255, 255, 255, 0.3);
}

.settings-btn, .chapter-btn, .auto-read-btn, .voice-btn, .back-home-btn {
  background: none;
  border: none;
  cursor: pointer;
  padding: 0.5rem;
  border-radius: 50%;
  transition: all 0.3s;
}

.back-home-btn {
  font-size: 1.3rem;
}

.back-home-btn:hover {
  background: rgba(255, 255, 255, 0.3);
}

.settings-btn:hover, .chapter-btn:hover:not(:disabled), 
.auto-read-btn:hover, .voice-btn:hover {
  background: rgba(255, 255, 255, 0.3);
}

.chapter-btn:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

.auto-read-btn.active, .voice-btn.speaking {
  animation: pulse 1s infinite;
}

@keyframes pulse {
  0%, 100% { transform: scale(1); }
  50% { transform: scale(1.1); }
}

.fade-enter-active, .fade-leave-active {
  transition: opacity 0.3s ease;
}

.fade-enter-from, .fade-leave-to {
  opacity: 0;
}

@media (max-width: 600px) {
  .reader-title {
    font-size: 1.2rem;
  }
}

.keyboard-hint-compact {
  text-align: center;
  color: #000;
  
}
</style>