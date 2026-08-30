@(
    # Each rule is intentionally explicit. Users can edit this file or copy
    # it into their generated configuration.
    @{
        Name = 'Timelapse recordings'
        RelativePath = 'timelapse'
        Extensions = @('.avi', '.mp4')
    }
    @{
        Name = 'Camera recordings'
        RelativePath = 'ipcam'
        Extensions = @('.avi', '.mp4')
    }
)
