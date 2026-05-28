# 📦 安装说明

## 系统要求

### 必需环境
- **Node.js**: 版本 ^20.19.0 或 >=22.12.0
- **npm**: 版本 10.5.2 或更高

### 检查已安装的版本

打开命令行工具，输入以下命令：

```bash
node --version
npm --version
```

如果未安装或版本不符合要求，请前往 [Node.js 官网](https://nodejs.org/) 下载安装。

---

## 安装步骤

### 方式一：使用启动脚本（推荐 ⭐）

**Windows 用户**：直接双击 `start.bat` 文件

脚本会自动完成以下操作：
1. ✅ 检查依赖是否已安装
2. ✅ 如未安装，自动执行 `npm install`
3. ✅ 启动开发服务器

### 方式二：手动安装

#### 步骤 1：打开命令行

按 `Win + R`，输入 `cmd`，回车

#### 步骤 2：进入项目目录

```bash
cd D:\nodeSever\novel-reader
```

#### 步骤 3：安装依赖

```bash
npm install
```

等待安装完成（约 1-2 分钟），看到类似以下输出：

```
added XXX packages in Xs
XX packages are looking for funding
```

#### 步骤 4：启动开发服务器

```bash
npm run dev
```

成功后会看到：

```
VITE v7.x.x  ready in xxx ms

➜  Local:   http://localhost:5173/
➜  Network: use --host to expose
```

#### 步骤 5：访问应用

复制终端显示的地址（如 `http://localhost:5173`）到浏览器打开。

---

## 验证安装

### 成功标志

✅ 浏览器成功打开应用  
✅ 看到"📖 小说阅读器"标题  
✅ 看到"请选择 TXT 文件"的提示  
✅ 可以点击"选择文件"按钮  

### 测试功能

1. 点击"选择文件"
2. 选择一个 `.txt` 文件（或使用项目中的示例文件 `public/sample.txt`）
3. 文件加载后应该能看到阅读界面
4. 尝试点击"下一行"或使用方向键

---

## 常见问题解决

### ❌ 问题 1：提示"npm 不是内部命令"

**原因**：未安装 Node.js 或环境变量未配置

**解决方案**：
1. 前往 https://nodejs.org/ 下载并安装 Node.js
2. 安装完成后重启命令行
3. 运行 `node --version` 和 `npm --version` 验证

### ❌ 问题 2：安装依赖时出错

**可能原因**：
- 网络连接问题
- npm 源速度慢

**解决方案**：

使用国内镜像源：

```bash
npm config set registry https://registry.npmmirror.com
npm install
```

或使用淘宝镜像：

```bash
npm install --registry=https://registry.npm.taobao.org
```

### ❌ 问题 3：端口 5173 被占用

**现象**：启动失败，提示端口已占用

**解决方案 1**：关闭占用端口的程序

```bash
# Windows 查看占用 5173 端口的进程
netstat -ano | findstr :5173
# 然后任务管理器结束对应进程
```

**解决方案 2**：修改 Vite 配置端口

编辑 `vite.config.ts`：

```typescript
export default defineConfig({
  server: {
    port: 5174  // 改为其他端口
  }
})
```

### ❌ 问题 4：中文乱码

**原因**：TXT 文件编码不是 UTF-8

**解决方案**：
1. 用记事本打开 TXT 文件
2. 点击"文件" → "另存为"
3. 在"编码"下拉框中选择"UTF-8"
4. 保存后重新上传

### ❌ 问题 5：页面空白或报错

**可能原因**：
- 浏览器版本太旧
- JavaScript 被禁用
- 缓存问题

**解决方案**：
1. 使用最新版 Chrome/Firefox/Edge
2. 清除浏览器缓存（Ctrl + Shift + Delete）
3. 检查浏览器控制台是否有错误信息（F12）

---

## 卸载方法

如需卸载本项目：

```bash
# 删除 node_modules 文件夹
rmdir /s /q node_modules

# 删除 package-lock.json
del package-lock.json
```

---

## 更新依赖

如果后续需要更新依赖包：

```bash
# 更新所有依赖
npm update

# 或者重新安装
rm -rf node_modules package-lock.json
npm install
```

---

## 生产环境部署

### 构建生产版本

```bash
npm run build
```

构建完成后会生成 `dist` 文件夹，包含优化后的静态文件。

### 本地预览生产构建

```bash
npm run preview
```

### 部署到服务器

将 `dist` 文件夹上传到任意 Web 服务器即可：

**Nginx 配置示例**：

```nginx
server {
    listen 80;
    server_name your-domain.com;
    
    root /path/to/dist;
    index index.html;
    
    location / {
        try_files $uri $uri/ /index.html;
    }
}
```

---

## 获取帮助

如果以上方法都无法解决问题：

1. 查看完整文档：[USAGE.md](./USAGE.md)
2. 查看项目总结：[PROJECT_SUMMARY.md](./PROJECT_SUMMARY.md)
3. 检查 Node.js 版本是否符合要求
4. 尝试在其他电脑上安装测试

---

**祝您使用愉快！** 🎉
