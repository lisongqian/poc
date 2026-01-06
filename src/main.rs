use libc::{S_IFBLK, S_IFMT, fstat, stat};
use std::fs::File;
use std::mem::zeroed;
use std::os::fd::{AsRawFd, RawFd};

fn is_block_device(fd: RawFd) -> bool {
    let mut st: stat = unsafe { zeroed() };
    let result = unsafe { fstat(fd, &mut st) };
    if result != 0 {
        return false;
    }
    (st.st_mode & S_IFMT) == S_IFBLK
}

fn main() {
    let block_dev_path = "/dev/sda";
    let regular_file_path = "/etc/hosts";


    if let Ok(block_dev) = File::open(block_dev_path) {
        println!(
            "'{}' is a block device: {}",
            block_dev_path,
            is_block_device(block_dev.as_raw_fd())
            libc::ioctl(block_dev.as_raw_fd(), libc::DISCARD, )
        );
    } else {
        eprintln!("Failed to open '{}'", block_dev_path);
    }

    if let Ok(regular_file) = File::open(regular_file_path) {
        println!(
            "'{}' is a block device: {}",
            regular_file_path,
            is_block_device(regular_file.as_raw_fd())
        );
    } else {
        eprintln!("Failed to open '{}'", regular_file_path);
    }
}
