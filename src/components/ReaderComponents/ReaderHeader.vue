<script setup lang="ts">
interface Props {
  fileName: string;
  isReading: boolean;
  progress: number;
  chaptersLength: number;
  autoReadEnabled: boolean;
  isSpeaking: boolean;
  showSettings: boolean;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'toggle-chapter-list'): void;
  (e: 'toggle-auto-read'): void;
  (e: 'toggle-speaking'): void;
  (e: 'toggle-settings'): void;
}>();
</script>

<template>
  <header class="reader-header">
    <div class="header-title-group">
      <h1 class="reader-title">{{ fileName || '📖 小说阅读器' }}</h1>
      <span v-if="isReading" class="progress-badge">{{ progress }}%</span>
    </div>
    <div class="header-actions">
      <!-- 章节目录按钮 -->
      <button 
        v-if="isReading" 
        @click="$emit('toggle-chapter-list')"
        class="chapter-btn"
        :title="`📑 章节目录 (${chaptersLength > 0 ? chaptersLength + '章' : '未检测到章节'})`"
        :disabled="chaptersLength === 0"
      >
        📑 {{ chaptersLength > 0 ? `(${chaptersLength})` : '' }}
      </button>
      
      <!-- 自动阅读按钮 -->
      <button 
        v-if="isReading" 
        @click="$emit('toggle-auto-read')"
        :class="['auto-read-btn', { active: autoReadEnabled }]"
        :title="autoReadEnabled ? '停止自动阅读' : '开始自动阅读'"
      >
        {{ autoReadEnabled ? '⏸️' : '▶️' }}
      </button>
      
      <!-- 语音朗读按钮 -->
      <button 
        v-if="isReading" 
        @click="$emit('toggle-speaking')"
        :class="['voice-btn', { speaking: isSpeaking }]"
        :title="isSpeaking ? '停止朗读' : '开始朗读'"
      >
        {{ isSpeaking ? '🔊' : '🔇' }}
      </button>
      
      <!-- 设置按钮 -->
      <button 
        v-if="isReading" 
        @click="$emit('toggle-settings')"
        class="settings-btn"
        title="⚙️ 设置"
      >
        ⚙️
      </button>
    </div>
  </header>
</template>

<style scoped>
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

.auto-read-btn {
  background: none;
  border: none;
  font-size: 1.4rem;
  cursor: pointer;
  padding: 0.5rem;
  border-radius: 6px;
  transition: all 0.3s;
}

.auto-read-btn.active {
  background: rgba(255, 255, 255, 0.2);
}

.voice-btn {
  background: none;
  border: none;
  font-size: 1.4rem;
  cursor: pointer;
  padding: 0.5rem;
  border-radius: 6px;
  transition: all 0.3s;
}

.voice-btn.speaking {
  background: rgba(255, 255, 255, 0.2);
}
</style>
