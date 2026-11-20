import SwiftUI

// MARK: - CommentsView

/// Right sidebar panel and FullScreen side-pane displaying YouTube comments for the current track.
struct CommentsView: View {
    @Environment(PlayerService.self) private var playerService
    @Environment(\.youTubeClient) private var youTubeClient

    var showsHeader: Bool = true
    var preferredWidth: CGFloat? = 320
    var showsPanel: Bool = true

    @State private var comments: [YouTubeComment] = []
    @State private var continuation: String?
    @State private var isLoading: Bool = false
    @State private var isLoadingMore: Bool = false
    @State private var errorMessage: String?
    @State private var loadedVideoId: String?

    @Namespace private var commentsNamespace

    var body: some View {
        CompatGlassContainer(spacing: 0) {
            VStack(spacing: 0) {
                if self.showsHeader {
                    self.headerView
                    Divider().opacity(0.3)
                }

                self.contentView
            }
            .frame(width: self.preferredWidth)
            .compatGlass(interactive: true, in: .rect(cornerRadius: 20), isEnabled: self.showsPanel)
            .compatGlassID("commentsPanel", in: self.commentsNamespace)
        }
        .compatGlassTransition(.materialize)
        .accessibilityIdentifier("comments.container")
        .task(id: self.playerService.currentTrack?.videoId) {
            await self.loadCommentsIfNeeded()
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "bubble.left.and.bubble.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.0, blue: 0.34))

                Text(String(localized: "Comments"))
                    .font(.headline)
                    .foregroundStyle(.primary)
            }

            Spacer()

            Button {
                withAnimation(AppAnimation.standard) {
                    self.playerService.showComments = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help(String(localized: "Close Comments"))
            .accessibilityLabel(String(localized: "Close Comments"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Content

    @ViewBuilder
    private var contentView: some View {
        if self.isLoading && self.comments.isEmpty {
            self.loadingView
        } else if let error = self.errorMessage, self.comments.isEmpty {
            self.errorView(error)
        } else if self.comments.isEmpty {
            self.emptyView
        } else {
            self.commentsList
        }
    }

    private var loadingView: some View {
        VStack(spacing: 12) {
            Spacer()
            ProgressView()
                .scaleEffect(0.8)
            Text(String(localized: "Loading comments..."))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 24))
                .foregroundStyle(.secondary)
            Text(message)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Button(String(localized: "Retry")) {
                Task { await self.fetchComments() }
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color(red: 1.0, green: 0.0, blue: 0.34))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "bubble.left")
                .font(.system(size: 28))
                .foregroundStyle(.secondary.opacity(0.6))
            Text(String(localized: "No comments available"))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
            Text(String(localized: "Comments may be turned off for this song."))
                .font(.system(size: 11))
                .foregroundStyle(.secondary.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var commentsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                ForEach(self.comments) { comment in
                    self.commentRow(comment)
                }

                if let _ = self.continuation {
                    HStack {
                        Spacer()
                        if self.isLoadingMore {
                            ProgressView()
                                .scaleEffect(0.7)
                        } else {
                            Button(String(localized: "Load more comments")) {
                                Task { await self.loadMore() }
                            }
                            .buttonStyle(.plain)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color(red: 1.0, green: 0.0, blue: 0.34))
                        }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding(14)
        }
    }

    private func commentRow(_ comment: YouTubeComment) -> some View {
        HStack(alignment: .top, spacing: 10) {
            // Author Avatar
            if let avatarURL = comment.authorAvatarURL {
                AsyncImage(url: avatarURL) { phase in
                    switch phase {
                    case let .success(image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    default:
                        Circle().fill(Color.white.opacity(0.12))
                    }
                }
                .frame(width: 28, height: 28)
                .clipShape(Circle())
            } else {
                Circle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 28, height: 28)
                    .overlay(
                        Text(comment.author.prefix(1))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.7))
                    )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(comment.author)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)

                    if let published = comment.publishedText {
                        Text(published)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }

                Text(comment.text)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)

                if let likes = comment.likeCountText, !likes.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "hand.thumbsup")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                        Text(likes)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 2)
                }
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Networking

    private func loadCommentsIfNeeded() async {
        guard let videoId = self.playerService.currentTrack?.videoId, !videoId.isEmpty else {
            self.comments = []
            self.continuation = nil
            self.loadedVideoId = nil
            return
        }

        guard self.loadedVideoId != videoId else { return }
        await self.fetchComments()
    }

    private func fetchComments() async {
        guard let videoId = self.playerService.currentTrack?.videoId, !videoId.isEmpty else { return }
        guard let client = self.youTubeClient else {
            self.errorMessage = String(localized: "Comments service unavailable")
            return
        }

        self.isLoading = true
        self.errorMessage = nil
        self.loadedVideoId = videoId

        do {
            let watchNext = try await client.getWatchNext(videoId: videoId)
            guard let token = watchNext.commentsContinuation, !token.isEmpty else {
                self.comments = []
                self.continuation = nil
                self.isLoading = false
                return
            }

            let page = try await client.getComments(continuation: token)
            self.comments = page.comments
            self.continuation = page.continuation
            self.isLoading = false
        } catch {
            self.errorMessage = String(localized: "Could not load comments")
            self.isLoading = false
        }
    }

    private func loadMore() async {
        guard let token = self.continuation, !token.isEmpty, !self.isLoadingMore else { return }
        guard let client = self.youTubeClient else { return }

        self.isLoadingMore = true
        do {
            let page = try await client.getComments(continuation: token)
            self.comments.append(contentsOf: page.comments)
            self.continuation = page.continuation
            self.isLoadingMore = false
        } catch {
            self.isLoadingMore = false
        }
    }
}

