<script setup lang="ts">
import { ref, computed, watch } from 'vue';

interface ChapterInfo {
  title: string;
  lineIndex: number;
  lineNumber: number;
}

interface Props {
  showChapterList: boolean;
  chapters: ChapterInfo[];
  currentLineIndex: number;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'update:showChapterList', value: boolean): void;
  (e: 'go-to-chapter', chapter: ChapterInfo): void;
}>();

// 计算当前所在的章节
const currentChapterIndex = computed(() => {
  if (props.chapters.length === 0) return -1;
  
  // 从后往前查找第一个 lineIndex 小于等于当前行索引的章节
  for (let i = props.chapters.length - 1; i >= 0; i--) {
    const chapter = props.chapters[i];
    if (chapter && chapter.lineIndex <= props.currentLineIndex) {
      return i;
    }
  }
  return -1;
});

// 监听 currentLineIndex 变化，自动滚动到当前章节
const chapterListRef = ref<HTMLDivElement | null>(null);
const hasScrolledToCurrent = ref(false);

// 滚动到当前章节的函数
const scrollToCurrentChapter = () => {
  if (chapterListRef.value && currentChapterIndex.value >= 0) {
    setTimeout(() => {
      const activeElement = chapterListRef.value?.querySelector('.chapter-item.active');
      if (activeElement) {
        activeElement.scrollIntoView({
          behavior: 'auto', // 瞬间滚动，不带动画
          block: 'center'
        });
        hasScrolledToCurrent.value = true;
      }
    }, 50); // 缩短等待时间
  }
};

// 监听显示状态和当前行索引的变化
watch([() => props.showChapterList, () => props.currentLineIndex], ([showChapterList]) => {
  if (showChapterList && !hasScrolledToCurrent.value) {
    scrollToCurrentChapter();
  }
}, { flush: 'post' });

const handleClose = () => {
  hasScrolledToCurrent.value = false; // 重置滚动标记
  emit('update:showChapterList', false);
};

const handleChapterClick = (chapter: ChapterInfo) => {
  emit('go-to-chapter', chapter);
};
</script>

<template>
  <transition name="fade">
    <div
      v-if="showChapterList"
      class="chapter-modal-overlay"
      @click.self="handleClose"
    >
      <div class="chapter-modal" @click.stop>
        <div class="chapter-header">
          <h2>📚 章节目录</h2>
          <button @click="handleClose" class="close-chapter">✕</button>
        </div>
        
        <!-- 当前章节提示 -->
        <div v-if="currentChapterIndex >= 0" class="current-chapter-info">
          <span class="info-label">当前章节：</span>
          <span class="info-title">{{ chapters[currentChapterIndex]?.title || '' }}</span>
        </div>

        <!-- 未检测到章节时的提示 -->
        <div v-if="chapters.length === 0" class="no-chapters-hint">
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
        <div v-else ref="chapterListRef" class="chapter-list">
          <div
            v-for="(chapter, index) in chapters"
            :key="index"
            :class="[
              'chapter-item',
              { active: index === currentChapterIndex },
            ]"
            @click="handleChapterClick(chapter)"
          >
            <span class="chapter-title">{{ chapter.title }}</span>
            <span class="chapter-line">第 {{ chapter.lineNumber }} 行</span>
          </div>
        </div>
      </div>
    </div>
  </transition>
</template>

<style scoped>
.chapter-modal-overlay {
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

.chapter-modal {
  background: white;
  border-radius: 16px;
  width: 100%;
  max-width: 800px;
  max-height: 80vh;
  display: flex;
  flex-direction: column;
  box-shadow: 0 10px 40px rgba(0, 0, 0, 0.3);
  overflow: hidden;
}

.chapter-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 1.25rem 1.5rem;
  border-bottom: 2px solid #f0f0f0;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
}

.chapter-header h2 {
  margin: 0;
  font-size: 1.5rem;
  font-weight: 600;
}

.close-chapter {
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

.close-chapter:hover {
  background: rgba(255, 255, 255, 0.3);
  transform: rotate(90deg);
}

/* 当前章节信息 */
.current-chapter-info {
  padding: 0.75rem 1.5rem;
  background: linear-gradient(135deg, #e3f2fd 0%, #f3e5f5 100%);
  border-bottom: 1px solid #e0e0e0;
  display: flex;
  align-items: center;
  gap: 0.5rem;
}

.info-label {
  font-weight: 600;
  color: #667eea;
  white-space: nowrap;
}

.info-title {
  color: #333;
  font-weight: 500;
  flex: 1;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.no-chapters-hint {
  padding: 3rem 2rem;
  text-align: center;
  color: #666;
}

.hint-icon {
  font-size: 4rem;
  margin-bottom: 1rem;
}

.hint-text {
  margin-top: 1rem;
  font-size: 0.9rem;
  color: #999;
  line-height: 1.8;
}

.chapter-list {
  flex: 1;
  overflow-y: auto;
  padding: 1rem;
}

.chapter-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0.75rem 1rem;
  margin-bottom: 0.5rem;
  background: #f8f9fa;
  border-radius: 8px;
  cursor: pointer;
  transition: all 0.3s;
  border-left: 3px solid transparent;
}

.chapter-item:hover {
  background: #e9ecef;
  border-left-color: #667eea;
  transform: translateX(4px);
}

.chapter-item.active {
  background: linear-gradient(135deg, #e3f2fd 0%, #bbdefb 100%);
  border-left-color: #667eea;
  font-weight: 600;
  box-shadow: 0 2px 8px rgba(102, 126, 234, 0.2);
  transform: scale(1.02);
}

.chapter-title {
  flex: 1;
  color: #333;
}

.chapter-line {
  font-size: 0.85rem;
  color: #999;
  margin-left: 1rem;
}

.fade-enter-active,
.fade-leave-active {
  transition: opacity 0.3s ease;
}

.fade-enter-from,
.fade-leave-to {
  opacity: 0;
}
</style>