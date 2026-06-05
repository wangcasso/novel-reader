<script setup lang="ts">
interface Props {
  showSettings: boolean;
  fontSize: number;
  enablePagination: boolean;
  linesPerPage: number;
  availableVoices: SpeechSynthesisVoice[];
  selectedVoice: SpeechSynthesisVoice | null;
  isSpeaking: boolean;
  autoReadEnabled: boolean;
  speechRate: number;
  autoReadSpeed: number;
  volume: number;
}

const props = defineProps<Props>();

const emit = defineEmits<{
  (e: 'update:showSettings', value: boolean): void;
  (e: 'increase-font-size'): void;
  (e: 'decrease-font-size'): void;
  (e: 'toggle-pagination'): void;
  (e: 'adjust-lines-per-page', delta: number): void;
  (e: 'change-voice', index: number): void;
  (e: 'toggle-speaking'): void;
  (e: 'toggle-auto-read'): void;
  (e: 'set-speed-preset', preset: 'slow' | 'medium' | 'fast'): void;
  (e: 'update:speechRate', value: number): void;
  (e: 'update:autoReadSpeed', value: number): void;
  (e: 'update:volume', value: number): void;
}>();

const handleClose = () => {
  emit('update:showSettings', false);
};

const handleFontSizeChange = (event: Event) => {
  const target = event.target as HTMLInputElement;
  const value = parseInt(target.value);
  if (value < 12 || value > 36) {
    target.value = Math.max(12, Math.min(36, value)).toString();
  }
};

const handleLinesPerPageChange = (event: Event) => {
  const target = event.target as HTMLInputElement;
  let value = parseInt(target.value);
  
  // 限制在有效范围内
  if (isNaN(value) || value < 10) {
    value = 10;
  } else if (value > 50) {
    value = 50;
  }
  
  // 计算与当前值的差值，通过 emit 通知父组件更新
  const delta = value - props.linesPerPage;
  if (delta !== 0) {
    emit('adjust-lines-per-page', delta);
  }
  
  // 确保输入框显示正确的值
  target.value = value.toString();
};
</script>

<template>
  <transition name="fade">
    <div 
      v-if="showSettings" 
      class="settings-modal-overlay" 
      @click.self="handleClose"
    >
      <div class="settings-modal">
        <div class="settings-header">
          <h2>⚙️ 阅读设置</h2>
          <button @click="handleClose" class="close-settings">✕</button>
        </div>
        
        <div class="settings-content">
          <!-- 左侧：基础设置 -->
          <div class="settings-section">
            <h3 class="section-title">📖 基础设置</h3>
            
            <!-- 字体大小 -->
            <div class="setting-group">
              <label class="group-label">字体大小：{{ fontSize }}px</label>
              <div class="font-controls">
                <button 
                  @click="$emit('decrease-font-size')" 
                  :disabled="fontSize <= 12" 
                  class="control-btn-icon"
                >
                  －
                </button>
                <input 
                  type="number" 
                  :value="fontSize"
                  @change="handleFontSizeChange"
                  class="font-input"
                  min="12"
                  max="36"
                />
                <button 
                  @click="$emit('increase-font-size')" 
                  :disabled="fontSize >= 36" 
                  class="control-btn-icon"
                >
                  ＋
                </button>
              </div>
            </div>

            <!-- 阅读模式 -->
            <div class="setting-group">
              <label class="group-label">📄 阅读模式</label>
              <div class="mode-toggle">
                <button
                  @click="$emit('toggle-pagination')"
                  :class="['mode-btn', { active: !enablePagination }]"
                >
                  📜 滚动模式
                </button>
                <button
                  @click="$emit('toggle-pagination')"
                  :class="['mode-btn', { active: enablePagination }]"
                >
                  📖 分页模式
                </button>
              </div>
              
              <!-- 每页行数设置（分页模式下） -->
              <div v-if="enablePagination" class="lines-per-page-setting">
                <label class="sub-label">每页显示行数</label>
                <div class="lines-input-group">
                  <button
                    @click="$emit('adjust-lines-per-page', -5)"
                    :disabled="linesPerPage <= 10"
                    class="control-btn-icon"
                  >
                    －
                  </button>
                  <input 
                    type="number"
                    :value="linesPerPage"
                    @change="handleLinesPerPageChange"
                    class="lines-input"
                    min="10"
                    max="50"
                    step="1"
                  />
                  <button
                    @click="$emit('adjust-lines-per-page', 5)"
                    :disabled="linesPerPage >= 50"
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
            <div class="setting-group" v-if="availableVoices.length > 0">
              <label class="group-label">选择语音</label>
              <select
                :value="selectedVoice"
                @change="$emit('change-voice', ($event.target as HTMLSelectElement).selectedIndex)"
                class="voice-select-large"
              >
                <option v-for="(voice, index) in availableVoices" :key="index" :value="voice">
                  {{ voice.name }} ({{ voice.lang }})
                </option>
              </select>
            </div>

            <!-- 朗读控制 -->
            <div class="setting-group">
              <label class="group-label">朗读控制</label>
              <div class="read-controls-grid">
                <button
                  @click="$emit('toggle-speaking')"
                  :class="['action-btn', 'speak-btn', { active: isSpeaking }]"
                >
                  {{ isSpeaking ? '⏹️ 停止' : '▶️ 开始' }}
                </button>
                
                <button
                  @click="$emit('toggle-auto-read')"
                  :class="['action-btn', 'auto-btn', { active: autoReadEnabled }]"
                >
                  {{ autoReadEnabled ? '⏸️ 自动中' : '🔄 自动阅读' }}
                </button>
              </div>
            </div>

            <!-- 语速和阅读速度 -->
            <div class="setting-group">
              <label class="group-label">⚡ 速度设置</label>
              
              <div class="speed-control-item">
                <label class="sub-label">朗读语速：{{ speechRate.toFixed(1) }}x</label>
                <input
                  type="range"
                  min="0.5"
                  max="2"
                  step="0.1"
                  :value="speechRate"
                  @input="$emit('update:speechRate', parseFloat(($event.target as HTMLInputElement).value))"
                  class="slider"
                />
                <div class="slider-labels">
                  <span>0.5x</span>
                  <span>1.0x</span>
                  <span>2.0x</span>
                </div>
              </div>

              <div class="speed-control-item">
                <label class="sub-label">自动翻页速度：{{ (autoReadSpeed / 1000).toFixed(1) }}秒/行</label>
                <div class="speed-presets-row">
                  <button
                    @click="$emit('set-speed-preset', 'slow')"
                    :class="['preset-btn', { active: autoReadSpeed === 5000 }]"
                  >
                    🐢 慢
                  </button>
                  <button
                    @click="$emit('set-speed-preset', 'medium')"
                    :class="['preset-btn', { active: autoReadSpeed === 3000 }]"
                  >
                    🚶 中
                  </button>
                  <button
                    @click="$emit('set-speed-preset', 'fast')"
                    :class="['preset-btn', { active: autoReadSpeed === 1500 }]"
                  >
                    🐇 快
                  </button>
                </div>
                <input
                  type="range"
                  min="1000"
                  max="10000"
                  step="500"
                  :value="autoReadSpeed"
                  @input="$emit('update:autoReadSpeed', parseFloat(($event.target as HTMLInputElement).value))"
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
            <div class="setting-group">
              <label class="group-label">🔈 音量</label>
              <input
                type="range"
                min="0"
                max="1"
                step="0.1"
                :value="volume"
                @input="$emit('update:volume', parseFloat(($event.target as HTMLInputElement).value))"
                class="slider"
              />
              <div class="slider-labels">
                <span>静音</span>
                <span>{{ Math.round(volume * 100) }}%</span>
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
</template>

<style scoped>
/* 样式保持不变，直接从原文件复制 */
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

@media (max-width: 768px) {
  .settings-content {
    grid-template-columns: 1fr;
  }
  
  .shortcut-hints {
    flex-direction: column;
    align-items: center;
  }
}
</style>