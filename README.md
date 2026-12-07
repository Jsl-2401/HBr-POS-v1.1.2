# HenryBrew Management — Hybrid Glass POS & Cafe OS

Ứng dụng POS & Quản lý quán cà phê hoạt động hoàn toàn độc lập dưới dạng Static Web App / PWA (triển khai trực tiếp trên **GitHub Pages** không cần backend riêng).

## Tính năng chính
- **Giao diện Hybrid Glass**: Kết hợp 3 ngôn ngữ **Frosted (Concept)**, **Clear (iOS Liquid Glass)** và **Blur (One UI)**, kèm hiệu ứng nút bấm nảy lò xo.
- **POS bán hàng**: Chọn bàn, chuyển bàn, gộp bàn, tùy chỉnh Size (M/L/XL) + % Đường + % Đá + Topping, mã giảm giá, tính tiền thừa, VietQR động, in bill 80mm.
- **Quầy pha chế (Barista KDS)**: Nhận đơn trực tiếp từ POS, theo dõi trạng thái `Chờ pha -> Đang pha -> Đã xong`.
- **Kho nguyên liệu thông minh**: Gắn công thức định lượng cho từng món, tự động trừ kho khi thanh toán và ghi nhật ký xuất/nhập kho.
- **Lưu trữ & Đồng bộ đa Cloud**: Hỗ trợ Firebase Realtime Database, Supabase (PostgreSQL REST), GitHub Gist, Google Drive (Apps Script), JSONBin.io, Cloudflare Workers / Custom REST API và sao lưu `.json`.

## Đưa lên GitHub Pages làm Web độc lập
1. Tạo repository mới trên GitHub (ví dụ `henrybrew-pos`).
2. Upload toàn bộ các file (`index.html`, `manifest.webmanifest`, `icon.svg`, `.nojekyll`, `README.md`).
3. Vào **Settings → Pages → Build and deployment → Source: Deploy from a branch**, chọn nhánh `main` và thư mục `/ (root)` → bấm **Save**.
4. Sau 1 phút, trang web độc lập của bạn sẽ chạy tại `https://<ten-github-cua-ban>.github.io/henrybrew-pos/`.
