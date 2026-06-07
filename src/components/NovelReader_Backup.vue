<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from "vue";

interface ReadingRecord {
  fileName: string;
  content: string;
  currentLineIndex: number;
  fontSize: number;
  timestamp: number;
}

interface ChapterInfo {
  title: string;
  lineIndex: number; // 章节在 lines 中的索引位置
  lineNumber: number; // 实际行号（从 1 开始）
}

interface NovelReaderState {
  fileName: string;
  lines: string[];
  fileContent: string; // 保存完整文件内容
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
  autoReadEnabled: boolean; // 是否启用自动阅读
  autoReadSpeed: number; // 自动阅读速度（毫秒间隔）
  autoReadTimer: number | null; // 自动阅读定时器 ID
  savedRecords: ReadingRecord[]; // 保存的阅读记录
  chapters: ChapterInfo[]; // 章节目录列表
  showChapterList: boolean; // 是否显示章节目录弹窗
  enablePagination: boolean; // 是否启用分页模式
  linesPerPage: number; // 每页显示的行数
  currentPage: number; // 当前页码（从 0 开始）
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
  autoReadEnabled: false, // 是否启用自动阅读
  autoReadSpeed: 3000, // 自动阅读速度（毫秒间隔）
  autoReadTimer: null, // 自动阅读定时器 ID
  savedRecords: [], // 保存的阅读记录
  chapters: [], // 章节目录列表
  showChapterList: false, // 是否显示章节目录弹窗
  enablePagination: true, // 是否启用分页模式
  linesPerPage: 10, // 每页显示的行数
  currentPage: 0, // 当前页码（从 0 开始）
});

const fileInputRef = ref<HTMLInputElement | null>(null);
const contentContainerRef = ref<HTMLDivElement | null>(null);

// 格式化时间显示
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

// ========== 缓存和阅读记录功能 ==========

// 从 localStorage 加载阅读记录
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

// 保存阅读记录到 localStorage
const saveReadingRecord = () => {
  if (!state.value.fileName || !state.value.fileContent) return;

  const record: ReadingRecord = {
    fileName: state.value.fileName,
    content: state.value.fileContent,
    currentLineIndex: state.value.currentLineIndex,
    fontSize: state.value.fontSize,
    timestamp: Date.now(),
  };

  // 查找是否已有同名文件记录
  const existingIndex = state.value.savedRecords.findIndex(
    (r) => r.fileName === record.fileName
  );
  if (existingIndex >= 0) {
    // 更新现有记录
    state.value.savedRecords[existingIndex] = record;
    console.log(`更新阅读记录：${record.fileName}`);
  } else {
    // 添加新记录（最多保存 10 本）
    if (state.value.savedRecords.length >= 10) {
      state.value.savedRecords.shift(); // 移除最早的记录
    }
    state.value.savedRecords.push(record);
    console.log(`新增阅读记录：${record.fileName}`);
  }

  // 保存到 localStorage
  try {
    localStorage.setItem(
      "novel-reading-records",
      JSON.stringify(state.value.savedRecords)
    );
  } catch (error) {
    console.error("保存阅读记录失败:", error);
  }
};

// 加载指定的阅读记录
const loadReadingRecord = (record: ReadingRecord) => {
  state.value.fileName = record.fileName;
  state.value.fileContent = record.content;
  state.value.lines = record.content.split("\n").filter((line) => line.trim());
  state.value.currentLineIndex = record.currentLineIndex;
  state.value.fontSize = record.fontSize;
  state.value.isReading = true;

  // 解析章节目录
  state.value.chapters = parseChapters(record.content);

  console.log(
    `已恢复阅读记录：${record.fileName} - 第 ${record.currentLineIndex + 1} 行`
  );
  console.log(`解析到 ${state.value.chapters.length} 个章节`);
};

// 删除指定的阅读记录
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

// 清除所有阅读记录
const clearAllRecords = () => {
  state.value.savedRecords = [];
  try {
    localStorage.removeItem("novel-reading-records");
    console.log("已清除所有阅读记录");
  } catch (error) {
    console.error("清除记录失败:", error);
  }
};

// ========== 章节目录功能 ==========

// 解析章节目录
const parseChapters = (content: string) => {
  const lines = content.split("\n").filter((line) => line.trim());
  const chapters: ChapterInfo[] = [];

  // 匹配常见的章节标题格式（优化版）
  const chapterPatterns = [
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*章\s*\S?.*/, // 第一章、第 1 章、第三章 章节名
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*节\s*\S?.*/, // 第一节、第 1 节
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*卷\s*\S?.*/, // 第一卷、第二卷
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*部\s*\S?.*/, // 第一部、第二部
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*集\s*\S?.*/, // 第一集
    /^第\s*[零一二三四五六七八九十百千万 0-9]+\s*回\s*\S?.*/, // 第一回
    /^Chapter\s+\d+.*$/i, // Chapter 1, Chapter 1 Title
    /^\d+\.\s+\S.*/, // 1. 标题、2. 标题
    /^【[^】]+】/, // 【标题】
    /^\[[^\]]+\]/, // [标题]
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
        break; // 匹配到一个模式就不再匹配其他模式
      }
    }
  });

  console.log(`解析到 ${chapters.length} 个章节`);
  return chapters;
};

// 跳转到指定章节
const goToChapter = (chapter: ChapterInfo) => {
  if (chapter.lineIndex >= 0 && chapter.lineIndex < state.value.lines.length) {
    goToLine(chapter.lineIndex);
    state.value.showChapterList = false;

    console.log(`已跳转到章节：${chapter.title}`);
  }
};

// 初始化语音合成
const initSpeechSynthesis = () => {
  if ("speechSynthesis" in window) {
    state.value.speechSynth = window.speechSynthesis;

    // 获取可用语音列表
    const loadVoices = () => {
      state.value.availableVoices = speechSynthesis.getVoices();
      // 优先选择中文语音
      const zhVoice = state.value.availableVoices.find(
        (voice) => voice.lang.includes("zh") || voice.lang.includes("CN")
      );
      if (zhVoice) {
        state.value.selectedVoice = zhVoice;
      }
    };

    loadVoices();

    // 某些浏览器需要等待语音列表加载
    if (speechSynthesis.onvoiceschanged !== undefined) {
      speechSynthesis.onvoiceschanged = loadVoices;
    }
  } else {
    console.warn("浏览器不支持语音合成");
  }
};

// 朗读当前行
const speakCurrentLine = () => {
  if (!state.value.speechSynth || !state.value.isSpeaking) return;

  const currentLine = state.value.lines[state.value.currentLineIndex];
  if (!currentLine) return;

  // 先停止之前的朗读（确保干净的状态）
  state.value.speechSynth.cancel();

  // 短暂延迟后再开始新的朗读，给浏览器准备时间
  setTimeout(() => {
    if (!state.value.isSpeaking) return;

    const utterance = new SpeechSynthesisUtterance(currentLine);

    // 设置语音
    if (state.value.selectedVoice) {
      utterance.voice = state.value.selectedVoice;
    }

    // 设置语速和音量
    utterance.rate = state.value.speechRate;
    utterance.volume = state.value.volume;

    // 朗读结束后的回调 - 这是关键！读完才跳转
    utterance.onend = () => {
      console.log(`第 ${state.value.currentLineIndex + 1} 行朗读完成`);

      // 如果已停止朗读或已到达最后一行，停止
      if (
        !state.value.isSpeaking ||
        state.value.currentLineIndex >= state.value.lines.length - 1
      ) {
        if (state.value.currentLineIndex >= state.value.lines.length - 1) {
          state.value.isSpeaking = false;
          // 如果同时开启了自动阅读，也一并停止
          if (state.value.autoReadEnabled) {
            stopAutoRead();
          }
          console.log("已读到最后一页最后一行");
        }
        return;
      }

      // 检查是否还在朗读状态（防止暂停后还继续）
      if (!state.value.isSpeaking) return;

      // 判断是否需要翻页
      const nextPageStartIndex =
        (state.value.currentPage + 1) * state.value.linesPerPage;
      const isAtPageEnd =
        state.value.currentLineIndex >= nextPageStartIndex - 1;

      // 如果在分页模式且当前页已读完，自动翻页
      if (
        state.value.enablePagination &&
        isAtPageEnd &&
        nextPageStartIndex < state.value.lines.length
      ) {
        state.value.currentPage++;
        state.value.currentLineIndex = nextPageStartIndex;
        saveReadingRecord();
        console.log(
          `自动翻到第 ${state.value.currentPage + 1} 页，从第 ${
            state.value.currentLineIndex + 1
          } 行开始`
        );
      } else {
        // 否则跳转到下一行
        state.value.currentLineIndex++;
        saveReadingRecord();
        console.log(`已跳转到第 ${state.value.currentLineIndex + 1} 行`);
      }

      // 递归调用自己，继续朗读下一行
      speakCurrentLine();
    };

    utterance.onerror = (event) => {
      // 打印错误警告
      console.warn("语音合成错误:", event.error);

      // 区分错误类型，不是一律关闭
      // interrupted 和 canceled 是正常现象（用户手动停止时触发）
      if (event.error !== "interrupted" && event.error !== "canceled") {
        console.warn("尝试重新初始化语音合成...");
        initSpeechSynthesis();

        // 延迟后重试
        setTimeout(() => {
          if (state.value.isSpeaking) {
            speakCurrentLine();
          }
        }, 1000);
      }
      // 如果是 interrupted 或 canceled 错误，忽略它（这是正常的）
    };

    // 开始朗读
    try {
      state.value.speechSynth?.speak(utterance);
      console.log(`开始朗读第 ${state.value.currentLineIndex + 1} 行`);
    } catch (error) {
      console.error("启动语音失败:", error);
      // 尝试重新初始化
      initSpeechSynthesis();
    }
  }, 100);
};

// 开始/停止朗读
const toggleSpeaking = () => {
  if (!state.value.speechSynth) {
    alert("您的浏览器不支持语音合成功能");
    return;
  }

  state.value.isSpeaking = !state.value.isSpeaking;

  if (state.value.isSpeaking) {
    // 如果开启了自动阅读，语音朗读会接管翻页逻辑
    speakCurrentLine();
  } else {
    state.value.speechSynth.cancel();
    // 如果停止了朗读但自动阅读还开着，切换到定时器模式
    if (state.value.autoReadEnabled) {
      stopAutoRead();
      setTimeout(() => startAutoRead(), 50);
    }
  }
};

// 暂停朗读
const pauseSpeaking = () => {
  if (state.value.speechSynth && state.value.isSpeaking) {
    state.value.speechSynth.pause();
  }
};

// 恢复朗读
const resumeSpeaking = () => {
  if (state.value.speechSynth && state.value.isSpeaking) {
    state.value.speechSynth.resume();
  }
};

// 停止朗读
const stopSpeaking = () => {
  if (state.value.speechSynth) {
    state.value.speechSynth.cancel();
    state.value.isSpeaking = false;
  }
};

// 切换语音
const changeVoice = (voiceIndex: number) => {
  if (voiceIndex >= 0 && voiceIndex < state.value.availableVoices.length) {
    state.value.selectedVoice = state.value.availableVoices[voiceIndex] || null;
    // 如果正在朗读，重新用新语音朗读
    if (state.value.isSpeaking) {
      stopSpeaking();
      setTimeout(() => speakCurrentLine(), 100);
    }
  }
};

// 计算进度
const progress = computed(() => {
  if (state.value.lines.length === 0) return 0;
  return Math.round(
    ((state.value.currentLineIndex + 1) / state.value.lines.length) * 100
  );
});

// 当前显示的行
const currentLines = computed(() => {
  const start = Math.max(0, state.value.currentLineIndex - 2);
  const end = Math.min(
    state.value.lines.length,
    state.value.currentLineIndex + 3
  );
  return state.value.lines.slice(start, end);
});

// 计算当前阅读行所在的页码（分页模式下）
const currentReadingPage = computed(() => {
  if (!state.value.enablePagination) return 0;
  return Math.floor(state.value.currentLineIndex / state.value.linesPerPage);
});

// 判断当前显示的页面是否是阅读页
const isOnReadingPage = computed(() => {
  if (!state.value.enablePagination) return true;
  return state.value.currentPage === currentReadingPage.value;
});

// 处理文件上传
const handleFileUpload = (event: Event) => {
  const target = event.target as HTMLInputElement;
  const file = target.files?.[0];

  if (!file) return;

  state.value.fileName = file.name;

  const reader = new FileReader();
  reader.onload = (e) => {
    const content = e.target?.result as string;

    // 检查是否有该文件的阅读记录
    const existingRecord = state.value.savedRecords.find(
      (r) => r.fileName === file.name
    );

    if (existingRecord) {
      // 有记录，直接恢复
      loadReadingRecord(existingRecord);
      console.log(`已恢复《${file.name}》的阅读进度`);
    } else {
      // 没有记录，新建
      state.value.fileContent = content;
      state.value.lines = content.split("\n").filter((line) => line.trim());
      state.value.currentLineIndex = 0;
      state.value.isReading = true;

      // 解析章节目录
      state.value.chapters = parseChapters(content);
      console.log(`解析到 ${state.value.chapters.length} 个章节`);

      // 保存新记录
      saveReadingRecord();
    }

    // 如果正在朗读，停止之前的朗读
    stopSpeaking();
  };
  reader.readAsText(file, "UTF-8");

  // 重置 input，允许重复上传同一文件
  target.value = "";
};

// 上一页
const previousPage = () => {
  if (!state.value.enablePagination) {
    console.log("[上一页] 分页模式未启用，跳过操作");
    return;
  }

  if (state.value.currentPage > 0) {
    const oldPage = state.value.currentPage;
    const oldLineIndex = state.value.currentLineIndex;

    state.value.currentPage--;
    // 更新到新的一页的第一行
    state.value.currentLineIndex =
      state.value.currentPage * state.value.linesPerPage;
    saveReadingRecord();

    console.log(
      `[上一页] 翻页成功：第 ${oldPage + 1} 页 → 第 ${
        state.value.currentPage + 1
      } 页`
    );
    console.log(
      `[上一页] 行索引变化：${oldLineIndex + 1} → ${
        state.value.currentLineIndex + 1
      }`
    );
    console.log(
      `[上一页] 当前页行数范围：${
        state.value.currentLineIndex + 1
      } - ${Math.min(
        (state.value.currentPage + 1) * state.value.linesPerPage,
        state.value.lines.length
      )}`
    );
    console.log(
      `[上一页] 总页数：${Math.ceil(
        state.value.lines.length / state.value.linesPerPage
      )}，总行数：${state.value.lines.length}`
    );

    // 如果在朗读状态，重新朗读新页面的第一行
    if (state.value.isSpeaking) {
      console.log("[上一页] 检测到朗读中，重置语音合成");
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      speakCurrentLine();
    }
  } else {
    console.log("[上一页] 已在第一页，无法继续翻页");
  }
};

// 下一页
const nextPage = () => {
  if (!state.value.enablePagination) return;

  const maxPage =
    Math.ceil(state.value.lines.length / state.value.linesPerPage) - 1;
  if (state.value.currentPage < maxPage) {
    state.value.currentPage++;
    // 更新到新的一页的第一行
    state.value.currentLineIndex =
      state.value.currentPage * state.value.linesPerPage;
    saveReadingRecord();

    console.log(
      `已翻到第 ${state.value.currentPage + 1} 页，从第 ${
        state.value.currentLineIndex + 1
      } 行开始`
    );

    // 如果在朗读状态，重新朗读新页面的第一行
    if (state.value.isSpeaking) {
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      speakCurrentLine();
    }
  } else {
    console.log("[下一页] 已是最后一页");
  }
};

// 回到当前阅读页（当用户翻页后不在阅读页时）
const goToReadingPage = () => {
  if (!state.value.enablePagination) return;
  
  const readingPage = currentReadingPage.value;
  
  if (state.value.currentPage !== readingPage) {
    state.value.currentPage = readingPage;
    
    // 不改变 currentLineIndex，只是切换视图到正确的页
    console.log(`已回到阅读页：第 ${readingPage + 1} 页，当前朗读第 ${state.value.currentLineIndex + 1} 行`);
  }
};

// 上一行
const previousLine = () => {
  if (state.value.currentLineIndex > 0) {
    state.value.currentLineIndex--;
    saveReadingRecord();

    // 如果正在朗读，重新朗读当前行（无缝切换）
    if (state.value.isSpeaking) {
      // 直接中断之前的朗读，立即开始新的朗读
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      // 立即开始朗读新位置，不要延迟
      speakCurrentLine();
    } else {
      console.log(`已跳转到第 ${state.value.currentLineIndex + 1} 行`);
    }
  }
};

// 下一行（仅在非朗读状态下使用）
const nextLine = () => {
  // 如果正在朗读，不执行任何操作（换行由 onend 回调自动处理）
  if (state.value.isSpeaking) {
    return;
  }

  if (state.value.currentLineIndex < state.value.lines.length - 1) {
    state.value.currentLineIndex++;
    saveReadingRecord();
    console.log(`已跳转到第 ${state.value.currentLineIndex + 1} 行`);
  }
};

// 跳转到指定行（点击某段）
const goToLine = (index: number) => {
  if (index >= 0 && index < state.value.lines.length) {
    const wasSpeaking = state.value.isSpeaking; // 记录之前的朗读状态
    
    // 单击只跳转，不清除选中状态（让用户保留视觉标记）
    state.value.currentLineIndex = index;
    saveReadingRecord();
    
    // 如果在分页模式下，计算应该在第几页
    if (state.value.enablePagination) {
      state.value.currentPage = Math.floor(index / state.value.linesPerPage);
    }
    
    // 如果之前在朗读，继续朗读选中的段落（无缝切换）
    if (wasSpeaking) {
      // 直接中断之前的朗读，立即开始新的朗读
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      // 立即开始朗读，不要延迟
      speakCurrentLine();
    } else {
      console.log(`已跳转到第 ${index + 1} 行`);
    }
  }
};

// 双击某行开始自动朗读
const handleLineDoubleClick = (index: number) => {
  if (index >= 0 && index < state.value.lines.length) {
    // 停止之前的朗读
    if (state.value.speechSynth) {
      state.value.speechSynth.cancel();
    }
    
    // 统一使用 currentLineIndex 跟踪当前行
    state.value.currentLineIndex = index;
    saveReadingRecord();
    
    // 如果在分页模式下，计算应该在第几页
    if (state.value.enablePagination) {
      state.value.currentPage = Math.floor(index / state.value.linesPerPage);
    }
    
    // 开启朗读并启用自动阅读
    state.value.isSpeaking = true;
    state.value.autoReadEnabled = true;
    
    // 立即开始朗读
    speakCurrentLine();
    
    console.log(`双击第 ${index + 1} 行，开始自动朗读`);
  }
};

// 调整每页行数（支持 +/- 按钮）
const adjustLinesPerPage = (delta: number) => {
  const newValue = state.value.linesPerPage + delta;
  state.value.linesPerPage = Math.max(10, Math.min(50, newValue));
};

// 处理进度条拖拽变化
const handleProgressChange = (event: Event) => {
  const target = event.target as HTMLInputElement;
  const newIndex = parseInt(target.value);
  
  if (newIndex >= 0 && newIndex < state.value.lines.length) {
    const wasSpeaking = state.value.isSpeaking; // 记录之前的朗读状态
    
    state.value.currentLineIndex = newIndex;
    saveReadingRecord();
    
    // 如果在分页模式下，计算应该在第几页
    if (state.value.enablePagination) {
      state.value.currentPage = Math.floor(newIndex / state.value.linesPerPage);
    }
    
    // 如果之前在朗读，重新朗读新位置
    if (wasSpeaking) {
      if (state.value.speechSynth) {
        state.value.speechSynth.cancel();
      }
      speakCurrentLine();
    }
    
    console.log(`进度条拖动到第 ${newIndex + 1} 行`);
  }
};

// 开始/暂停阅读
const toggleReading = () => {
  if (state.value.isReading) {
    // 暂停：完全停止所有功能
    state.value.isReading = false;
    stopSpeaking(); // 停止朗读
    stopAutoRead(); // 停止自动阅读
    // 不删除文件和记录，只是暂停
  } else {
    // 继续：恢复阅读状态
    state.value.isReading = true;
  }
};

// 重置阅读器（重新选择文件）
const resetReader = () => {
  // 先保存当前阅读记录
  saveReadingRecord();

  stopSpeaking();
  state.value.fileName = "";
  state.value.fileContent = "";
  state.value.lines = [];
  state.value.currentLineIndex = 0;
  state.value.isReading = false;
  state.value.isSpeaking = false;
  state.value.autoReadEnabled = false;
};

// 字体大小控制
const increaseFontSize = () => {
  state.value.fontSize = Math.min(state.value.fontSize + 2, 36);
};

const decreaseFontSize = () => {
  state.value.fontSize = Math.max(state.value.fontSize - 2, 12);
};

// ========== 分页功能 ==========

// 计算总页数
const totalPages = computed(() => {
  if (!state.value.enablePagination) return 1;
  return Math.ceil(state.value.lines.length / state.value.linesPerPage);
});

// 获取当前页的行范围
const getCurrentPageLines = () => {
  if (!state.value.enablePagination) {
    // 滚动模式：返回所有行
    return state.value.lines;
  }

  // 分页模式：返回当前页的行
  const start = state.value.currentPage * state.value.linesPerPage;
  const end = Math.min(
    start + state.value.linesPerPage,
    state.value.lines.length
  );
  return state.value.lines.slice(start, end);
};

// 切换分页模式
const togglePagination = () => {
  state.value.enablePagination = !state.value.enablePagination;
  if (state.value.enablePagination) {
    // 启用分页时，计算当前应该在第几页
    state.value.currentPage = Math.floor(
      state.value.currentLineIndex / state.value.linesPerPage
    );
  }
  console.log(`分页模式已${state.value.enablePagination ? "开启" : "关闭"}`);
};

// ========== 自动阅读功能 ==========

// 开始自动阅读
const startAutoRead = () => {
  if (state.value.autoReadEnabled || !state.value.isReading) return;

  state.value.autoReadEnabled = true;

  // 如果正在朗读，让朗读来驱动翻页（语音结束事件触发）
  if (state.value.isSpeaking) {
    // 朗卖结束时会自动跳转，不需要额外处理
    return;
  }

  // 如果没有开启朗读，使用定时器方式（兼容旧逻辑）
  autoReadNextLine();
  state.value.autoReadTimer = window.setInterval(() => {
    autoReadNextLine();
  }, state.value.autoReadSpeed);
};

// 停止自动阅读
const stopAutoRead = () => {
  if (!state.value.autoReadEnabled) return;

  state.value.autoReadEnabled = false;

  if (state.value.autoReadTimer !== null) {
    clearInterval(state.value.autoReadTimer);
    state.value.autoReadTimer = null;
  }
};

// 切换自动阅读
const toggleAutoRead = () => {
  if (state.value.autoReadEnabled) {
    stopAutoRead();
  } else {
    startAutoRead();
  }
};

// 自动阅读下一行（仅在未开启语音时使用定时器）
const autoReadNextLine = () => {
  if (!state.value.isReading) {
    stopAutoRead();
    return;
  }

  if (state.value.currentLineIndex >= state.value.lines.length - 1) {
    // 已经读到最后一行，停止自动阅读
    stopAutoRead();
    return;
  }

  nextLine();
};

// 设置自动阅读速度
const setAutoReadSpeed = (speed: number) => {
  state.value.autoReadSpeed = speed;

  // 如果正在自动阅读，重启定时器以应用新速度
  if (state.value.autoReadEnabled) {
    stopAutoRead();
    setTimeout(() => startAutoRead(), 50);
  }
};

// 快速设置速度预设
const setSpeedPreset = (preset: "slow" | "medium" | "fast") => {
  switch (preset) {
    case "slow":
      setAutoReadSpeed(5000); // 5 秒一行
      break;
    case "medium":
      setAutoReadSpeed(3000); // 3 秒一行
      break;
    case "fast":
      setAutoReadSpeed(1500); // 1.5 秒一行
      break;
  }
};

// 键盘快捷键
const handleKeyPress = (event: KeyboardEvent) => {
  if (!state.value.isReading) return;

  switch (event.key) {
    case "ArrowDown":
    case " ":
      event.preventDefault();
      if (state.value.enablePagination) {
        nextPage(); // 分页模式下翻到下一页
      } else {
        nextLine(); // 滚动模式下到下一行
      }
      break;
    case "ArrowUp":
      event.preventDefault();
      if (state.value.enablePagination) {
        previousPage(); // 分页模式下翻到上一页
      } else {
        previousLine(); // 滚动模式下到上一行
      }
      break;
    case "ArrowRight":
      event.preventDefault();
      if (state.value.enablePagination) {
        nextPage(); // 右箭头翻到下一页
      }
      break;
    case "ArrowLeft":
      event.preventDefault();
      if (state.value.enablePagination) {
        previousPage(); // 左箭头翻到上一页
      }
      break;
    case "l":
    case "L":
      // L 键切换朗读
      event.preventDefault();
      toggleSpeaking();
      break;
    case "a":
    case "A":
      // A 键切换自动阅读
      event.preventDefault();
      toggleAutoRead();
      break;
  }
};

onMounted(() => {
  window.addEventListener("keydown", handleKeyPress);
  initSpeechSynthesis();
  loadReadingRecords();
});

onUnmounted(() => {
  window.removeEventListener("keydown", handleKeyPress);
  stopSpeaking();
  stopAutoRead(); // 清理自动阅读定时器
});
</script>

<template>
  <div class="novel-reader">
    <!-- 头部 -->
    <header class="reader-header">
      <div class="header-title-group">
        <h1 class="reader-title">{{ state.fileName || '📖 小说阅读器' }}</h1>
        <span v-if="state.isReading" class="progress-badge">{{ progress }}%</span>
      </div>
      <div class="header-actions">
        <!-- 章节目录按钮 -->
        <button 
          v-if="state.isReading" 
          @click="state.showChapterList = true"
          class="chapter-btn"
          :title="`📑 章节目录 (${state.chapters.length > 0 ? state.chapters.length + '章' : '未检测到章节'})`"
          :disabled="state.chapters.length === 0"
        >
          📑 {{ state.chapters.length > 0 ? `(${state.chapters.length})` : '' }}
        </button>
        
        <!-- 自动阅读按钮 -->
        <button 
          v-if="state.isReading" 
          @click="toggleAutoRead"
          :class="['auto-read-btn', { active: state.autoReadEnabled }]"
          :title="state.autoReadEnabled ? '停止自动阅读' : '开始自动阅读'"
        >
          {{ state.autoReadEnabled ? '⏸️' : '▶️' }}
        </button>
        
        <!-- 语音朗读按钮 -->
        <button 
          v-if="state.isReading" 
          @click="toggleSpeaking"
          :class="['voice-btn', { speaking: state.isSpeaking }]"
          :title="state.isSpeaking ? '停止朗读' : '开始朗读'"
        >
          {{ state.isSpeaking ? '🔊' : '🔇' }}
        </button>
        
        <!-- 设置按钮 -->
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

    <!-- 章节目录弹窗 -->
    <transition name="fade">
      <div
        v-if="state.showChapterList"
        class="chapter-modal-overlay"
        @click="state.showChapterList = false"
      >
        <div class="chapter-modal" @click.stop>
          <div class="chapter-header">
            <h2>📚 章节目录</h2>
            <button
              @click="state.showChapterList = false"
              class="close-chapter"
            >
              ✕
            </button>
          </div>

          <!-- 未检测到章节时的提示 -->
          <div v-if="state.chapters.length === 0" class="no-chapters-hint">
            <div class="hint-icon">🔍</div>
            <p>未检测到章节标题</p>
            <p class="hint-text">
              章节标题通常格式：<br />
              • 第一章、第二章...<br />
              • Chapter 1、Chapter 2...<br />
              • 第一卷、第二卷...<br />
              • 【标题】或 [标题]<br />
              • 或其他常见章节格式
            </p>
          </div>

          <!-- 章节列表 -->
          <div v-else class="chapter-list">
            <div
              v-for="(chapter, index) in state.chapters"
              :key="index"
              :class="[
                'chapter-item',
                { active: state.currentLineIndex === chapter.lineIndex },
              ]"
              @click="goToChapter(chapter)"
            >
              <span class="chapter-title">{{ chapter.title }}</span>
              <span class="chapter-line">第 {{ chapter.lineNumber }} 行</span>
            </div>
          </div>
        </div>
      </div>
    </transition>

    <!-- 设置弹窗 -->
    <transition name="fade">
      <div v-if="state.showSettings" class="settings-modal-overlay" @click.self="state.showSettings = false">
        <div class="settings-modal">
          <div class="settings-header">
            <h2>⚙️ 阅读设置</h2>
            <button @click="state.showSettings = false" class="close-settings">✕</button>
          </div>
          
          <div class="settings-content">
            <!-- 左侧：基础设置 -->
            <div class="settings-section">
              <h3 class="section-title">📖 基础设置</h3>
              
              <!-- 字体大小 -->
              <div class="setting-group">
                <label class="group-label">字体大小：{{ state.fontSize }}px</label>
                <div class="font-controls">
                  <button @click="decreaseFontSize" :disabled="state.fontSize <= 12" class="control-btn-icon">
                    －
                  </button>
                  <input 
                    type="number" 
                    v-model.number="state.fontSize"
                    @change="state.fontSize = Math.max(12, Math.min(36, state.fontSize))"
                    class="font-input"
                    min="12"
                    max="36"
                  />
                  <button @click="increaseFontSize" :disabled="state.fontSize >= 36" class="control-btn-icon">
                    ＋
                  </button>
                </div>
              </div>

              <!-- 阅读模式 -->
              <div class="setting-group">
                <label class="group-label">📄 阅读模式</label>
                <div class="mode-toggle">
                  <button
                    @click="togglePagination"
                    :class="['mode-btn', { active: !state.enablePagination }]"
                  >
                    📜 滚动模式
                  </button>
                  <button
                    @click="togglePagination"
                    :class="['mode-btn', { active: state.enablePagination }]"
                  >
                    📖 分页模式
                  </button>
                </div>
                
                <!-- 每页行数设置（分页模式下） -->
                <div v-if="state.enablePagination" class="lines-per-page-setting">
                  <label class="sub-label">每页显示行数</label>
                  <div class="lines-input-group">
                    <button
                      @click="adjustLinesPerPage(-5)"
                      :disabled="state.linesPerPage <= 10"
                      class="control-btn-icon"
                    >
                      －
                    </button>
                    <input 
                      type="number"
                      v-model.number="state.linesPerPage"
                      @change="state.linesPerPage = Math.max(10, Math.min(50, state.linesPerPage))"
                      class="lines-input"
                      min="10"
                      max="50"
                      step="1"
                    />
                    <button
                      @click="adjustLinesPerPage(5)"
                      :disabled="state.linesPerPage >= 50"
                      class="control-btn-icon"
                    >
                      ＋
                    </button>
                  </div>
                  <p class="hint-text">范围：10-50 行，支持直接输入自定义数值</p>
                </div>
              </div>
            </div>

            <!-- 右侧：语音与朗读设置 -->
            <div class="settings-section">
              <h3 class="section-title">🔊 语音与朗读</h3>
              
              <!-- 语音选择 -->
              <div class="setting-group" v-if="state.availableVoices.length > 0">
                <label class="group-label">选择语音</label>
                <select
                  v-model="state.selectedVoice"
                  @change="changeVoice(state.availableVoices.findIndex(v => v === state.selectedVoice))"
                  class="voice-select-large"
                >
                  <option v-for="(voice, index) in state.availableVoices" :key="index" :value="voice">
                    {{ voice.name }} ({{ voice.lang }})
                  </option>
                </select>
              </div>

              <!-- 朗读控制 -->
              <div class="setting-group">
                <label class="group-label">朗读控制</label>
                <div class="read-controls-grid">
                  <button
                    @click="toggleSpeaking"
                    :class="['action-btn', 'speak-btn', { active: state.isSpeaking }]"
                  >
                    {{ state.isSpeaking ? '⏹️ 停止' : '▶️ 开始' }}
                  </button>
                  
                  <button
                    @click="toggleAutoRead"
                    :class="['action-btn', 'auto-btn', { active: state.autoReadEnabled }]"
                  >
                    {{ state.autoReadEnabled ? '⏸️ 自动中' : '🔄 自动阅读' }}
                  </button>
                </div>
              </div>

              <!-- 语速和阅读速度 -->
              <div class="setting-group">
                <label class="group-label">⚡ 速度设置</label>
                
                <div class="speed-control-item">
                  <label class="sub-label">朗读语速：{{ state.speechRate.toFixed(1) }}x</label>
                  <input
                    type="range"
                    min="0.5"
                    max="2"
                    step="0.1"
                    v-model.number="state.speechRate"
                    class="slider"
                  />
                  <div class="slider-labels">
                    <span>0.5x</span>
                    <span>1.0x</span>
                    <span>2.0x</span>
                  </div>
                </div>

                <div class="speed-control-item">
                  <label class="sub-label">自动翻页速度：{{ (state.autoReadSpeed / 1000).toFixed(1) }}秒/行</label>
                  <div class="speed-presets-row">
                    <button
                      @click="setSpeedPreset('slow')"
                      :class="['preset-btn', { active: state.autoReadSpeed === 5000 }]"
                    >
                      🐢 慢
                    </button>
                    <button
                      @click="setSpeedPreset('medium')"
                      :class="['preset-btn', { active: state.autoReadSpeed === 3000 }]"
                    >
                      🚶 中
                    </button>
                    <button
                      @click="setSpeedPreset('fast')"
                      :class="['preset-btn', { active: state.autoReadSpeed === 1500 }]"
                    >
                      🐇 快
                    </button>
                  </div>
                  <input
                    type="range"
                    min="1000"
                    max="10000"
                    step="500"
                    v-model.number="state.autoReadSpeed"
                    @change="setAutoReadSpeed(state.autoReadSpeed)"
                    class="slider"
                  />
                  <div class="slider-labels">
                    <span>1 秒</span>
                    <span>5.5 秒</span>
                    <span>10 秒</span>
                  </div>
                </div>
              </div>

              <!-- 音量控制 -->
              <div class="setting-group" v-if="state.speechSynth">
                <label class="group-label">🔈 音量</label>
                <input
                  type="range"
                  min="0"
                  max="1"
                  step="0.1"
                  v-model.number="state.volume"
                  class="slider"
                />
                <div class="slider-labels">
                  <span>静音</span>
                  <span>{{ Math.round(state.volume * 100) }}%</span>
                  <span>最大</span>
                </div>
              </div>
            </div>
          </div>

          <!-- 底部快捷键提示 -->
          <div class="settings-footer">
            <div class="shortcut-hints">
              <span class="shortcut-item">⌨️ <strong>L</strong> 开关朗读</span>
              <span class="shortcut-item">⌨️ <strong>A</strong> 开关自动阅读</span>
              <span class="shortcut-item">🖱️ <strong>单击</strong> 跳转</span>
              <span class="shortcut-item">🖱️ <strong>双击</strong> 开始自动朗读</span>
            </div>
          </div>
        </div>
      </div>
    </transition>

    <!-- 主要内容区 -->
    <main class="reader-content">
      <!-- 未选择文件时的提示 -->
      <div v-if="!state.isReading" class="upload-section">
        <div class="upload-placeholder">
          <div class="upload-icon">📄</div>
          <h2>请选择 TXT 文件</h2>
          <p>支持 .txt 格式的小说文件</p>
          <p class="feature-hint">✨ 自动保存阅读记录，下次继续阅读</p>

          <!-- 最近阅读记录 -->
          <div v-if="state.savedRecords.length > 0" class="recent-records">
            <h3>📚 最近阅读</h3>
            <div class="record-list">
              <div
                v-for="(record, index) in state.savedRecords"
                :key="index"
                class="record-item"
                @click="loadReadingRecord(record)"
              >
                <div class="record-info">
                  <span class="record-name">{{ record.fileName }}</span>
                  <span class="record-progress"
                    >第 {{ record.currentLineIndex + 1 }} 行</span
                  >
                  <span class="record-time">{{
                    formatTime(record.timestamp)
                  }}</span>
                </div>
                <button
                  @click.stop="deleteReadingRecord(record.fileName)"
                  class="delete-btn"
                  title="删除记录"
                >
                  🗑️
                </button>
              </div>
            </div>
            <button @click="clearAllRecords" class="clear-all-btn">
              清除所有记录
            </button>
          </div>

          <input
            ref="fileInputRef"
            type="file"
            accept=".txt"
            @change="handleFileUpload"
            class="file-input"
          />
          <button @click="fileInputRef?.click()" class="upload-btn">
            选择文件
          </button>
        </div>
      </div>

      <!-- 阅读区域 -->
      <div v-else class="reading-section">
        <div ref="contentContainerRef" class="text-container">
          <!-- 分页模式 -->
          <template v-if="state.enablePagination">
            <div
              v-for="(line, index) in getCurrentPageLines()"
              :key="state.currentPage * state.linesPerPage + index"
              :class="[
                'text-line',
                {
                  active: state.currentLineIndex === (state.currentPage * state.linesPerPage + index),
                },
              ]"
              :style="{ fontSize: `${state.fontSize}px` }"
              @click="goToLine(state.currentPage * state.linesPerPage + index)"
              @dblclick="handleLineDoubleClick(state.currentPage * state.linesPerPage + index)"
            >
              {{ line }}
            </div>
          </template>

          <!-- 滚动模式 -->
          <template v-else>
            <div
              v-for="(line, index) in currentLines"
              :key="state.currentLineIndex - 2 + index"
              :class="[
                'text-line',
                {
                  active: state.currentLineIndex === (state.currentLineIndex - 2 + index),
                },
              ]"
              :style="{ fontSize: `${state.fontSize}px` }"
              @click="goToLine(state.currentLineIndex - 2 + index)"
              @dblclick="handleLineDoubleClick(state.currentLineIndex - 2 + index)"
            >
              {{ line }}
            </div>
          </template>
        </div>

        <!-- 进度条 -->
        <div class="progress-bar-container">
          <input
            type="range"
            :min="0"
            :max="state.lines.length - 1"
            :value="state.currentLineIndex"
            @input="handleProgressChange"
            class="progress-slider"
          />
        </div>

        <!-- 控制按钮（整合分页信息） -->
        <div class="controls-compact">
          <!-- 分页模式下的控制按钮 -->
          <template v-if="state.enablePagination">
            <div class="control-group-compact">
              <button
                @click="previousPage"
                :disabled="state.currentPage === 0"
                class="control-btn-small"
              >
                ←
              </button>
              
              <div class="page-info-mini">
                <span class="page-current-mini">{{ state.currentPage + 1 }} / {{ totalPages }}</span>
                <span class="separator-mini">|</span>
                <span class="line-info-mini">{{ state.linesPerPage }}行/页</span>
              </div>
              
              <button
                @click="nextPage"
                :disabled="state.currentPage >= totalPages - 1"
                class="control-btn-small"
              >
                →
              </button>
            </div>
            
            <!-- 回到阅读页按钮（当不在阅读页时显示） -->
            <button
              v-if="!isOnReadingPage && state.isSpeaking"
              @click="goToReadingPage"
              class="control-btn-return"
              title="回到当前朗读页"
            >
              📍 回到第{{ currentReadingPage + 1 }}页
            </button>
            
            <button @click="toggleReading" class="control-btn-main">
              {{ state.isReading ? "⏸️" : "▶️" }}
            </button>
          </template>
          
          <!-- 滚动模式下的控制按钮 -->
          <template v-else>
            <button
              @click="previousLine"
              :disabled="state.currentLineIndex === 0"
              class="control-btn-small"
            >
              ←
            </button>
            
            <button @click="toggleReading" class="control-btn-main">
              {{ state.isReading ? "⏸️" : "▶️" }}
            </button>
            
            <button
              @click="nextLine"
              :disabled="state.currentLineIndex >= state.lines.length - 1"
              class="control-btn-small"
            >
              →
            </button>
          </template>
        </div>

        <div class="keyboard-hint-compact">
          💡 ← → 翻页 · L 朗读 · A 自动阅读
        </div>
      </div>
    </main>
  </div>
</template>

<style scoped>
.novel-reader {
  width: 95%;
  max-width: 100%; /* 完全自适应，不限制最大宽度 */
  margin: 0 auto;
  min-height: 100vh;
  background-color: #fff;
  box-shadow: 0 0 20px rgba(0, 0, 0, 0.1);
}

.reader-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0.5rem 1.5rem;  /* 进一步减少上下内边距 */
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  height: 45px;  /* 固定更小的高度 */
}

.header-title-group {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  flex: 1;
  min-width: 0;  /* 允许缩小 */
}

.reader-title {
  margin: 0;
  font-size: 1.2rem;  /* 稍微减小字体 */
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

/* ========== 设置按钮样式 ========== */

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

/* ========== 章节目录按钮样式 ========== */

.chapter-btn {
  background: none;
  border: none;
  font-size: 1.4rem;
  cursor: pointer;
  color: white;
  padding: 0.5rem 0.75rem;
  border-radius: 6px;
  transition: all 0.3s;
  margin-right: 0.5rem;
  display: flex;
  align-items: center;
  gap: 0.25rem;
}

.chapter-btn:hover:not(:disabled) {
  background: rgba(255, 255, 255, 0.3);
  transform: scale(1.1);
}

.chapter-btn:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}

/* ========== 分页控制样式 ========== */

.page-btn {
  background: none;
  border: none;
  font-size: 1.3rem;
  cursor: pointer;
  color: white;
  padding: 0.5rem;
  border-radius: 6px;
  transition: all 0.3s;
  margin-right: 0.5rem;
  opacity: 0.7;
}

.page-btn:hover:not(:disabled) {
  background: rgba(255, 255, 255, 0.3);
  transform: scale(1.1);
  opacity: 1;
}

.page-btn:disabled {
  opacity: 0.3;
  cursor: not-allowed;
}

.pagination-controls {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
}

.pagination-toggle-btn {
  padding: 0.75rem 1.5rem;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  border: none;
  border-radius: 8px;
  font-size: 1rem;
  cursor: pointer;
  transition: all 0.3s;
  font-weight: 600;
}

.pagination-toggle-btn:hover {
  transform: translateY(-2px);
  box-shadow: 0 4px 12px rgba(102, 126, 234, 0.4);
}

.pagination-toggle-btn.active {
  background: linear-gradient(135deg, #764ba2 0%, #667eea 100%);
  box-shadow: 0 2px 8px rgba(102, 126, 234, 0.3);
}

.lines-per-page-control {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  justify-content: center;
}

.lines-per-page-control button {
  width: 36px;
  height: 36px;
  border: 2px solid #667eea;
  background: white;
  color: #667eea;
  border-radius: 6px;
  font-size: 1.2rem;
  cursor: pointer;
  transition: all 0.3s;
}

.lines-per-page-control button:hover:not(:disabled) {
  background: #667eea;
  color: white;
}

.lines-per-page-control button:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}

.current-lines {
  font-size: 1.1rem;
  font-weight: 600;
  color: #333;
  min-width: 40px;
  text-align: center;
}


/* ========== 淡入淡出动画 ========== */

.fade-enter-active,
.fade-leave-active {
  transition: opacity 0.3s ease;
}

.fade-enter-from,
.fade-leave-to {
  opacity: 0;
}

/* ========== 设置弹窗样式 ========== */

.settings-modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.5);
  display: flex;
  justify-content: center;
  align-items: center;
  z-index: 1001;
  padding: 1rem;
}

.settings-modal {
  background: white;
  border-radius: 16px;
  width: 100%;
  max-width: 900px;
  max-height: 85vh;
  display: flex;
  flex-direction: column;
  box-shadow: 0 10px 40px rgba(0, 0, 0, 0.3);
  overflow: hidden;
}

.settings-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 1.25rem 1.5rem;
  border-bottom: 2px solid #f0f0f0;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
}

.settings-header h2 {
  margin: 0;
  font-size: 1.5rem;
  font-weight: 600;
}

.close-settings {
  background: rgba(255, 255, 255, 0.2);
  border: none;
  font-size: 1.5rem;
  cursor: pointer;
  color: white;
  width: 40px;
  height: 40px;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  transition: all 0.3s;
}

.close-settings:hover {
  background: rgba(255, 255, 255, 0.3);
  transform: rotate(90deg);
}

.settings-content {
  flex: 1;
  overflow-y: auto;
  padding: 1.5rem;
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(350px, 1fr));
  gap: 1.5rem;
}

.settings-section {
  background: #f8f9fa;
  border-radius: 12px;
  padding: 1.25rem;
}

.section-title {
  margin: 0 0 1rem 0;
  font-size: 1.1rem;
  color: #667eea;
  font-weight: 600;
  padding-bottom: 0.75rem;
  border-bottom: 2px solid #e0e0e0;
}

.setting-group {
  margin-bottom: 1.5rem;
}

.setting-group:last-child {
  margin-bottom: 0;
}

.group-label {
  display: block;
  font-weight: 600;
  color: #333;
  margin-bottom: 0.75rem;
  font-size: 0.95rem;
}

.sub-label {
  display: block;
  font-size: 0.85rem;
  color: #666;
  margin-bottom: 0.5rem;
}

.hint-text {
  margin-top: 0.5rem;
  font-size: 0.8rem;
  color: #999;
  line-height: 1.5;
}

/* 字体控制 */
.font-controls {
  display: flex;
  gap: 0.75rem;
  align-items: center;
}

.control-btn-icon {
  width: 40px;
  height: 40px;
  border: 2px solid #667eea;
  background: white;
  color: #667eea;
  border-radius: 8px;
  font-size: 1.5rem;
  cursor: pointer;
  transition: all 0.3s;
  display: flex;
  align-items: center;
  justify-content: center;
  font-weight: bold;
}

.control-btn-icon:hover:not(:disabled) {
  background: #667eea;
  color: white;
}

.control-btn-icon:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}

.font-input {
  flex: 1;
  padding: 0.5rem;
  border: 2px solid #e0e0e0;
  border-radius: 8px;
  text-align: center;
  font-size: 1rem;
  font-weight: 600;
}

.font-input:focus {
  outline: none;
  border-color: #667eea;
}

/* 阅读模式切换 */
.mode-toggle {
  display: flex;
  gap: 0.75rem;
}

.mode-btn {
  flex: 1;
  padding: 0.75rem 1rem;
  border: 2px solid #e0e0e0;
  background: white;
  border-radius: 8px;
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.3s;
}

.mode-btn.active {
  border-color: #667eea;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
}

.mode-btn:hover:not(.active) {
  border-color: #667eea;
  background: #f0f0ff;
}

/* 每页行数设置 */
.lines-per-page-setting {
  margin-top: 1rem;
  padding: 1rem;
  background: white;
  border-radius: 8px;
}

.lines-input-group {
  display: flex;
  gap: 0.75rem;
  align-items: center;
}

.lines-input {
  flex: 1;
  padding: 0.5rem;
  border: 2px solid #e0e0e0;
  border-radius: 8px;
  text-align: center;
  font-size: 1.1rem;
  font-weight: 600;
}

.lines-input:focus {
  outline: none;
  border-color: #667eea;
}

/* 语音选择 */
.voice-select-large {
  width: 100%;
  padding: 0.75rem;
  border: 2px solid #e0e0e0;
  border-radius: 8px;
  font-size: 0.95rem;
  background: white;
  cursor: pointer;
}

.voice-select-large:focus {
  outline: none;
  border-color: #667eea;
}

/* 朗读控制网格 */
.read-controls-grid {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: 0.75rem;
}

.action-btn {
  padding: 0.75rem 1rem;
  border: none;
  border-radius: 8px;
  font-size: 0.95rem;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.3s;
}

.speak-btn {
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
}

.speak-btn.active {
  background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
}

.auto-btn {
  background: linear-gradient(135deg, #4facfe 0%, #00f2fe 100%);
  color: white;
}

.auto-btn.active {
  background: linear-gradient(135deg, #43e97b 0%, #38f9d7 100%);
}

.action-btn:hover {
  opacity: 0.9;
  transform: translateY(-2px);
}

/* 速度控制 */
.speed-control-item {
  margin-bottom: 1rem;
}

.speed-control-item:last-child {
  margin-bottom: 0;
}

.speed-presets-row {
  display: flex;
  gap: 0.5rem;
  margin-bottom: 0.75rem;
}

.preset-btn {
  flex: 1;
  padding: 0.5rem;
  border: 2px solid #e0e0e0;
  background: white;
  border-radius: 6px;
  font-size: 0.85rem;
  cursor: pointer;
  transition: all 0.3s;
}

.preset-btn.active {
  border-color: #667eea;
  background: #f0f0ff;
  color: #667eea;
  font-weight: 600;
}

.slider {
  width: 100%;
  height: 6px;
  -webkit-appearance: none;
  appearance: none;
  background: #e0e0e0;
  border-radius: 3px;
  outline: none;
}

.slider::-webkit-slider-thumb {
  -webkit-appearance: none;
  appearance: none;
  width: 18px;
  height: 18px;
  background: #667eea;
  border-radius: 50%;
  cursor: pointer;
  transition: background 0.3s;
}

.slider::-webkit-slider-thumb:hover {
  background: #764ba2;
}

.slider-labels {
  display: flex;
  justify-content: space-between;
  margin-top: 0.5rem;
  font-size: 0.75rem;
  color: #999;
}

/* 设置底部提示 */
.settings-footer {
  padding: 1rem 1.5rem;
  border-top: 1px solid #e0e0e0;
  background: #f8f9fa;
}

.shortcut-hints {
  display: flex;
  flex-wrap: wrap;
  gap: 1rem;
  justify-content: center;
}

.shortcut-item {
  display: inline-flex;
  align-items: center;
  gap: 0.5rem;
  padding: 0.5rem 0.75rem;
  background: white;
  border-radius: 6px;
  font-size: 0.85rem;
  color: #666;
  border: 1px solid #e0e0e0;
}

.shortcut-item strong {
  color: #667eea;
  font-weight: 700;
}

/* 响应式适配 */
@media (max-width: 768px) {
  .settings-content {
    grid-template-columns: 1fr;
  }
  
  .shortcut-hints {
    flex-direction: column;
    align-items: center;
  }
}

/* ========== 原有的旧设置面板样式（已废弃） ========== */

.settings-panel {
  /* 已废弃，使用新的弹窗样式 */
  display: none;
}

/* ========== 设置面板样式 ========== */

/* ========== 阅读记录列表样式 ========== */

.recent-records {
  width: 100%;
  max-width: 600px;
  margin: 1.5rem auto;
  padding: 1.5rem;
  background: white;
  border-radius: 12px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
}

.recent-records h3 {
  margin: 0 0 1rem 0;
  color: #667eea;
  font-size: 1.1rem;
}

.record-list {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
  max-height: 400px;
  overflow-y: auto;
}

.record-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0.75rem 1rem;
  background: #f8f9fa;
  border-radius: 8px;
  cursor: pointer;
  transition: all 0.3s;
  border-left: 3px solid transparent;
}

.record-item:hover {
  background: #e9ecef;
  border-left-color: #667eea;
  transform: translateX(4px);
}

.record-info {
  display: flex;
  flex-direction: column;
  gap: 0.25rem;
  flex: 1;
}

.record-name {
  font-weight: 600;
  color: #333;
  font-size: 0.95rem;
}

.record-progress {
  font-size: 0.85rem;
  color: #667eea;
}

.record-time {
  font-size: 0.8rem;
  color: #999;
}

.delete-btn {
  background: none;
  border: none;
  font-size: 1.2rem;
  cursor: pointer;
  padding: 0.25rem 0.5rem;
  opacity: 0.6;
  transition: all 0.3s;
  border-radius: 4px;
}

.delete-btn:hover {
  background: #ffebee;
  opacity: 1;
}

.clear-all-btn {
  width: 100%;
  margin-top: 1rem;
  padding: 0.75rem;
  background: white;
  border: 2px solid #ffcdd2;
  color: #e57373;
  border-radius: 8px;
  font-size: 0.9rem;
  cursor: pointer;
  transition: all 0.3s;
}

.clear-all-btn:hover {
  background: #ffebee;
  border-color: #ef5350;
}

.panel-buttons {
  display: flex;
  gap: 1rem;
  margin-top: 1rem;
}

.reset-btn,
.close-settings {
  width: 100%;
  padding: 0.75rem;
  margin-top: 0.5rem;
  border: none;
  border-radius: 6px;
  cursor: pointer;
  font-weight: 500;
  transition: all 0.3s;
}

.reset-btn {
  background: #f44336;
  color: white;
}

.reset-btn:hover {
  background: #d32f2f;
}

.close-settings {
  background: #f0f0f0;
  color: #333;
}

.close-settings:hover {
  background: #e0e0e0;
}

.slide-down-enter-active,
.slide-down-leave-active {
  transition: all 0.3s ease;
}

.slide-down-enter-from,
.slide-down-leave-to {
  transform: translateY(-20px);
  opacity: 0;
}

.reader-content {
  padding: 0.25rem 1.5rem;  /* 进一步减少外层 padding */
}

.upload-section {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 60vh;
}

.upload-placeholder {
  text-align: center;
  padding: 3rem;
  border: 2px dashed #ddd;
  border-radius: 12px;
  background: #fafafa;
}

.upload-icon {
  font-size: 4rem;
  margin-bottom: 1rem;
}

.upload-placeholder h2 {
  margin: 0 0 0.5rem 0;
  color: #333;
}

.upload-placeholder p {
  margin: 0 0 1.5rem 0;
  color: #666;
}

.feature-hint {
  margin-top: 1rem;
  color: #667eea;
  font-size: 0.9rem;
}

.file-input {
  display: none;
}

.upload-btn {
  padding: 1rem 2rem;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  border: none;
  border-radius: 8px;
  font-size: 1rem;
  cursor: pointer;
  transition: transform 0.3s;
}

.upload-btn:hover {
  transform: translateY(-2px);
}

.reading-section {
  display: flex;
  flex-direction: column;
  gap: 0.5rem;  /* 进一步减少间距 */
  padding-bottom: 80px; /* 为固定底部按钮预留空间 */
}

.text-container {
  min-height: 75vh;  /* 增加最小高度到 75% 视口 */
  max-height: 80vh;  /* 增加最大高度限制 */
  padding: 1.5rem;   /* 减少内边距 */
  background: #fafafa;
  border-radius: 12px;
  line-height: 2.0;  /* 保持行高 */
  width: 100%;
  max-width: 100%;   /* 完全自适应 */
  overflow-wrap: break-word;
  word-break: break-all;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.05);
}

.text-line {
  padding: 0.75rem 0; /* 增加行间距 */
  color: #555; /* 加深文字颜色 */
  cursor: pointer;
  transition: all 0.3s;
  border-left: 3px solid transparent;
  padding-left: 1.5rem; /* 增加左侧内边距 */
  font-family: "Microsoft YaHei", "PingFang SC", sans-serif; /* 使用中文字体 */
}

.text-line:hover {
  background: #f0f0f0;
  color: #333;
}

.text-line.active {
  background: linear-gradient(90deg, rgba(102, 126, 234, 0.1), transparent);
  color: #333;
  font-weight: 600;
  border-left-color: #667eea;
}

.progress-bar-container {
  padding: 0 1rem;
}

.progress-slider {
  width: 100%;
  height: 4px;  /* 更细的进度条 */
  -webkit-appearance: none;
  appearance: none;
  background: #e0e0e0;
  border-radius: 2px;
  outline: none;
}

.progress-slider::-webkit-slider-thumb {
  -webkit-appearance: none;
  appearance: none;
  width: 16px;  /* 更小的滑块 */
  height: 16px;
  background: #667eea;
  border-radius: 50%;
  cursor: pointer;
  transition: background 0.3s;
}

.progress-slider::-webkit-slider-thumb:hover {
  background: #764ba2;
}

/* 紧凑版控制按钮 */
.controls-compact {
  display: flex;
  gap: 0.75rem;
  justify-content: center;
  align-items: center;
  position: fixed;
  bottom: 0;
  left: 50%;
  transform: translateX(-50%);
  width: 95%;
  max-width: 100%;
  padding: 0.5rem;  /* 减少内边距 */
  background: linear-gradient(to bottom, rgba(255, 255, 255, 0), rgba(255, 255, 255, 0.95));
  backdrop-filter: blur(10px);
  border-top: 1px solid rgba(102, 126, 234, 0.15);
  z-index: 100;
  height: 45px;  /* 固定更小的高度 */
}

.control-group-compact {
  display: flex;
  align-items: center;
  gap: 0.5rem;
}

.page-info-mini {
  display: flex;
  align-items: center;
  gap: 0.35rem;
  min-width: 120px;
  justify-content: center;
}

.page-current-mini {
  font-weight: 600;
  color: #667eea;
  font-size: 0.85rem;
  white-space: nowrap;
}

.separator-mini {
  color: #ccc;
  font-size: 0.75rem;
}

.line-info-mini {
  font-size: 0.75rem;
  color: #999;
  white-space: nowrap;
}

.control-btn-small {
  padding: 0.4rem 0.75rem;
  background: white;
  border: 1px solid #667eea;
  color: #667eea;
  border-radius: 6px;
  font-size: 0.9rem;
  cursor: pointer;
  transition: all 0.3s;
  min-width: 40px;
}

.control-btn-small:hover:not(:disabled) {
  background: #667eea;
  color: white;
}

.control-btn-small:disabled {
  opacity: 0.4;
  cursor: not-allowed;
}

.control-btn-main {
  padding: 0.5rem 1.5rem;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  border: none;
  border-radius: 8px;
  font-size: 1rem;
  cursor: pointer;
  transition: all 0.3s;
  min-width: 60px;
}

.control-btn-main:hover:not(:disabled) {
  opacity: 0.9;
  transform: translateY(-1px);
}

/* 回到阅读页按钮 */
.control-btn-return {
  padding: 0.4rem 1rem;
  background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
  color: white;
  border: none;
  border-radius: 8px;
  font-size: 0.85rem;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.3s;
  animation: pulse 2s infinite;
}

.control-btn-return:hover {
  opacity: 0.9;
  transform: translateY(-2px);
  box-shadow: 0 4px 12px rgba(245, 87, 108, 0.4);
}

@keyframes pulse {
  0%, 100% {
    transform: scale(1);
  }
  50% {
    transform: scale(1.05);
  }
}

.keyboard-hint {
  text-align: center;
  color: #999;
  font-size: 0.8rem;
  padding: 0.25rem;
  position: fixed;
  bottom: 70px; /* 在控制按钮上方 */
  left: 50%;
  transform: translateX(-50%);
  width: 95%;
  max-width: 100%;  /* 完全自适应 */
  background: rgba(255, 255, 255, 0.9);
  backdrop-filter: blur(5px);
  z-index: 99;
}

.keyboard-hint-compact {
  text-align: center;
  color: #000;
  font-size: 0.75rem;
  padding: 0.2rem;
  position: fixed;
  bottom: 50px; /* 在控制按钮上方 */
  left: 50%;
  transform: translateX(-50%);
  width: 95%;
  max-width: 100%;
  background: transparent;  /* 移除背景，更简洁 */
  z-index: 99;
}

@media (max-width: 600px) {
  .reader-title {
    font-size: 1.2rem;
  }

  .upload-placeholder {
    padding: 2rem 1rem;
  }

  /* 小屏幕上底部按钮的适配 */
  .controls {
    /* 已废弃，使用 controls-compact 替代 */
    display: none;
  }

  .control-btn {
    /* 已废弃，使用 control-btn-small 和 control-btn-main 替代 */
    display: none;
  }

  /* 小屏幕上键盘提示的适配 */
  .keyboard-hint {
    bottom: 70px;
    font-size: 0.8rem;
    padding: 0.4rem;
  }
}
</style>
