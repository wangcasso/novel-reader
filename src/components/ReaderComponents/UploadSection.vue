<script setup lang="ts">
import { ref } from 'vue';

interface ReadingRecord {
  fileName: string;
  currentLineIndex: number;
  timestamp: number;
}

interface Props {
  savedRecords: ReadingRecord[];
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'file-upload', event: Event, encoding: string): void;
  (e: 'load-record', record: ReadingRecord): void;
  (e: 'delete-record', fileName: string): void;
  (e: 'clear-all'): void;
}>();

const fileInputRef = ref<HTMLInputElement | null>(null);

const selectedEncoding = ref<string>('auto');

const encodingOptions = [
  { value: 'auto', label: '🔍 自动检测' },
  { value: 'UTF-8', label: 'UTF-8' },
  { value: 'GBK', label: 'GBK' },
  { value: 'GB18030', label: 'GB18030' },
  { value: 'GB2312', label: 'GB2312' },
  { value: 'Big5', label: 'Big5 (繁体)' },
  { value: 'Shift_JIS', label: 'Shift_JIS (日文)' },
];

const triggerFileInput = () => {
  fileInputRef.value?.click();
};

const handleFileChange = (event: Event) => {
  emit('file-upload', event, selectedEncoding.value);
};

const formatTime = (timestamp: number) => {
  const now = Date.now();
  const diff = now - timestamp;
  const minutes = Math.floor(diff / 60000);
  const hours = Math.floor(diff / 3600000);
  const days = Math.floor(diff / 86400000);

  if (minutes < 1) return "刚刚";
  if (minutes < 60) return `${minutes}分钟前`;
  if (hours < 24) return `${hours}小时前`;
  if (days < 7) return `${days}天前`;

  const date = new Date(timestamp);
  return `${date.getMonth() + 1}/${date.getDate()}`;
};
</script>

<template>
  <div class="upload-section">
    <div class="upload-placeholder">
      <div class="upload-icon">📄</div>
      <h2>请选择 TXT 文件</h2>
      <p>支持 .txt 格式的小说文件</p>
      <p class="feature-hint">✨ 自动保存阅读记录，下次继续阅读</p>

      <!-- 最近阅读记录 -->
      <div v-if="savedRecords.length > 0" class="recent-records">
        <h3>📚 最近阅读</h3>
        <div class="record-list">
          <div
            v-for="(record, index) in savedRecords"
            :key="index"
            class="record-item"
            @click="$emit('load-record', record)"
          >
            <div class="record-info">
              <span class="record-name">{{ record.fileName }}</span>
              <span class="record-progress">第 {{ record.currentLineIndex + 1 }} 行</span>
              <span class="record-time">{{ formatTime(record.timestamp) }}</span>
            </div>
            <button
              @click.stop="$emit('delete-record', record.fileName)"
              class="delete-btn"
              title="删除记录"
            >
              🗑️
            </button>
          </div>
        </div>
        <button @click="$emit('clear-all')" class="clear-all-btn">
          清除所有记录
        </button>
      </div>

      <div class="encoding-selector">
        <label class="encoding-label">文件编码：</label>
        <select v-model="selectedEncoding" class="encoding-select">
          <option v-for="option in encodingOptions" :key="option.value" :value="option.value">
            {{ option.label }}
          </option>
        </select>
      </div>
      
      <input
        ref="fileInputRef"
        type="file"
        accept=".txt"
        @change="handleFileChange"
        class="file-input"
      />
      <button @click="triggerFileInput" class="upload-btn">
        选择文件
      </button>
    </div>
  </div>
</template>

<style scoped>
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

.encoding-selector {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 0.75rem;
  margin-bottom: 1.5rem;
}

.encoding-label {
  font-size: 0.95rem;
  color: #666;
  font-weight: 500;
}

.encoding-select {
  padding: 0.5rem 1rem;
  border: 2px solid #e0e0e0;
  border-radius: 8px;
  font-size: 0.95rem;
  background: white;
  cursor: pointer;
  min-width: 160px;
  transition: all 0.3s;
}

.encoding-select:focus {
  outline: none;
  border-color: #667eea;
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
</style>