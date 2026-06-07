<script setup lang="ts">
interface Props {
  enablePagination: boolean;
  currentPage: number;
  totalPages: number;
  linesPerPage: number;
  currentLineIndex: number;
  totalLines: number;
  isSpeaking: boolean;
  isOnReadingPage: boolean;
  currentReadingPage: number;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'previous-page'): void;
  (e: 'next-page'): void;
  (e: 'go-to-reading-page'): void;
  (e: 'toggle-reading'): void;
  (e: 'previous-line'): void;
  (e: 'next-line'): void;
}>();
</script>

<template>
  <div class="controls-compact">
    <!-- 分页模式下的控制按钮 -->
    <template v-if="enablePagination">
      <div class="control-group-compact">
        <button
          @click="$emit('previous-page')"
          :disabled="currentPage === 0"
          class="control-btn-small"
        >
          ←
        </button>
        
        <div class="page-info-mini">
          <span class="page-current-mini">{{ currentPage + 1 }} / {{ totalPages }}</span>
          <span class="separator-mini">|</span>
          <span class="line-info-mini">{{ linesPerPage }}行/页</span>
        </div>
        
        <button
          @click="$emit('next-page')"
          :disabled="currentPage >= totalPages - 1"
          class="control-btn-small"
        >
          →
        </button>
      </div>
      
      <!-- 回到阅读页按钮 - 常驻显示 -->
      <button
        @click="$emit('go-to-reading-page')"
        class="control-btn-return"
        :class="{ 'active': !isOnReadingPage && isSpeaking }"
        title="回到当前朗读页"
      >
        📍 回到第{{ currentReadingPage + 1 }}页
      </button>
      
      <button @click="$emit('toggle-reading')" class="control-btn-main">
        {{ currentPage >= totalPages - 1 ? "⏸️" : "▶️" }}
      </button>
    </template>
    
    <!-- 滚动模式下的控制按钮 -->
    <template v-else>
      <button
        @click="$emit('previous-line')"
        :disabled="currentLineIndex === 0"
        class="control-btn-small"
      >
        ←
      </button>
      
      <button @click="$emit('toggle-reading')" class="control-btn-main">
        ▶️
      </button>
      
      <button
        @click="$emit('next-line')"
        :disabled="currentLineIndex >= totalLines - 1"
        class="control-btn-small"
      >
        →
      </button>
    </template>
  </div>
</template>

<style scoped>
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
  padding: 0.5rem;
  background: linear-gradient(to bottom, rgba(255, 255, 255, 0), rgba(255, 255, 255, 0.95));
  backdrop-filter: blur(10px);
  border-top: 1px solid rgba(102, 126, 234, 0.15);
  z-index: 100;
  height: 45px;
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

.control-btn-return {
  padding: 0.4rem 1rem;
  background: #e0e0e0;
  color: #999;
  border: 1px solid #ddd;
  border-radius: 8px;
  font-size: 0.85rem;
  font-weight: 600;
  cursor: default;
  transition: all 0.3s;
  min-width: 120px;
  white-space: nowrap;
}

.control-btn-return.active {
  background: linear-gradient(135deg, #f093fb 0%, #f5576c 100%);
  color: white;
  border: none;
  cursor: pointer;
  animation: pulse 2s infinite;
}

.control-btn-return:hover {
  opacity: 0.9;
}

.control-btn-return.active:hover {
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
</style>